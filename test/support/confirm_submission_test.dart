// Confirm submission is the ONLY screen that posts /requests (docs/request-flow.md).
// Covers: body shape incl. analysis_id (§5), Idempotency-Key lifecycle (§5, §10),
// 422 handling, 429, 401, success.
import 'package:flutter/material.dart' show Size;
import 'package:flutter_test/flutter_test.dart';

import 'fixtures.dart';
import 'harness.dart';
import 'screens.dart';

final _uuid = RegExp(
  r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
);

Future<void> openConfirm(
  WidgetTester tester,
  FakeApi api,
  Future<void> Function(RouteLog log) body, {
  Object? payload,
  Size size = const Size(1080, 2600),
}) => withApi(api, () async {
  final log = await launch(
    tester,
    const ConfirmSubmissionScreen(),
    arguments: payload ?? confirmPayload(),
    token: 'tok',
    size: size,
  );
  await pumpFrames(tester);
  await body(log);
});

/// "متابعة الإرسال" opens the sheet; "إرسال الطلب" sends.
Future<void> send(WidgetTester tester) async {
  await tapText(tester, 'متابعة الإرسال');
  await pumpFrames(tester);
  await tapText(tester, 'إرسال الطلب');
  await pumpFrames(tester);
}

void main() {
  testWidgets('POST body follows the contract and carries analysis_id', (
    tester,
  ) async {
    final api = FakeApi()..reply('POST', '/requests', 201, createdRequest());
    await openConfirm(tester, api, (_) async {
      await send(tester);
      final call = api.calls('POST', '/requests').single;
      expect(call.json['title'], 'Wi-Fi is down');
      expect(
        call.json['description'],
        'No connection in the library since this morning.',
      );
      expect(call.json['department_id'], 1);
      expect(call.json['location'], isNull);
      expect(call.json['analysis_id'], 101);
      expect(call.json.containsKey('name'), isFalse);
      expectContractHeaders(api);
    });
  });

  testWidgets('no analysis (analysis failed) => analysis_id is omitted', (
    tester,
  ) async {
    final api = FakeApi()..reply('POST', '/requests', 201, createdRequest());
    await openConfirm(tester, api, payload: confirmPayload(analysisId: null), (
      _,
    ) async {
      await send(tester);
      expect(
        api.calls('POST', '/requests').single.json.containsKey('analysis_id'),
        isFalse,
      );
    });
  });

  testWidgets('sends an Idempotency-Key that is a UUID', (tester) async {
    final api = FakeApi()..reply('POST', '/requests', 201, createdRequest());
    await openConfirm(tester, api, (_) async {
      await send(tester);
      final key = api
          .calls('POST', '/requests')
          .single
          .header('idempotency-key');
      expect(key, isNotNull);
      expect(_uuid.hasMatch(key!), isTrue, reason: 'got "$key"');
    });
  });

  testWidgets('retrying the SAME payload after a 500 reuses the key', (
    tester,
  ) async {
    final api = FakeApi()
      ..replySequence('POST', '/requests', [
        (_) => jsonResponse(500, errorJson('server_error', 'Oops')),
        (_) => jsonResponse(201, createdRequest()),
      ]);
    await openConfirm(tester, api, (_) async {
      await send(tester);
      await send(tester);
      final calls = api.calls('POST', '/requests');
      expect(calls, hasLength(2));
      expect(
        calls[1].header('idempotency-key'),
        calls[0].header('idempotency-key'),
      );
    });
  });

  testWidgets('422 errors.analysis_id: dropped, NEW key, sent again without it', (
    tester,
  ) async {
    const msg =
        'The selected analysis is invalid, expired, already used, or not available.';
    final api = FakeApi()
      ..replySequence('POST', '/requests', [
        (_) => jsonResponse(
          422,
          errorJson('validation_failed', 'Invalid.', {
            'analysis_id': [msg],
          }),
        ),
        (_) => jsonResponse(201, createdRequest()),
      ]);
    await openConfirm(tester, api, (log) async {
      await send(tester);
      expect(
        find.text(msg),
        findsOneWidget,
        reason: 'field message shown in the banner',
      );
      expect(log.top, '/under_test');

      await send(tester);
      final calls = api.calls('POST', '/requests');
      expect(calls, hasLength(2));
      expect(calls[1].json.containsKey('analysis_id'), isFalse);
      expect(
        calls[1].header('idempotency-key'),
        isNot(calls[0].header('idempotency-key')),
        reason: 'the payload changed, so the key must change (§10)',
      );
    });
  });

  testWidgets('422 on a form field pops back so New request can show it', (
    tester,
  ) async {
    final api = FakeApi()
      ..reply(
        'POST',
        '/requests',
        422,
        errorJson('validation_failed', 'Invalid.', {
          'title': ['Too short.'],
        }),
      );
    await openConfirm(tester, api, (log) async {
      await send(tester);
      expect(log.top, '/base', reason: 'popped back towards New request');
    });
  });

  testWidgets('201 and a 200 replay both show the success state', (
    tester,
  ) async {
    for (final status in [201, 200]) {
      final api = FakeApi()
        ..reply('POST', '/requests', status, createdRequest());
      await openConfirm(tester, api, (_) async {
        await send(tester);
        expect(find.text('تم إرسال الطلب بنجاح'), findsOneWidget);
        expect(find.textContaining('555'), findsWidgets);
      });
    }
  });

  testWidgets('429 shows the countdown and blocks sending (§10)', (
    tester,
  ) async {
    final api = FakeApi()
      ..reply(
        'POST',
        '/requests',
        429,
        errorJson('too_many_requests', 'Slow down.'),
        {'retry-after': '37'},
      );
    await openConfirm(tester, api, (_) async {
      await send(tester);
      expect(find.textContaining('37'), findsWidgets);
      await tapText(tester, 'متابعة الإرسال'); // disabled during the countdown
      await pumpFrames(tester);
      expect(
        find.text('إرسال الطلب'),
        findsNothing,
        reason: 'the sheet must not open',
      );
      expect(api.calls('POST', '/requests'), hasLength(1));
    });
  });

  testWidgets('a 401 clears the token and routes to /login', (tester) async {
    final api = FakeApi()
      ..reply(
        'POST',
        '/requests',
        401,
        errorJson('unauthenticated', 'Unauthenticated.'),
      );
    await openConfirm(tester, api, (log) async {
      await send(tester);
      await expectLoggedOut(log);
    });
  });

  testWidgets('opened without a payload: explains and sends nothing', (
    tester,
  ) async {
    final api = FakeApi();
    await openConfirm(tester, api, payload: 'not a map', (_) async {
      expect(find.textContaining('لا توجد بيانات طلب'), findsOneWidget);
      await tapText(tester, 'متابعة الإرسال'); // disabled: no payload
      await pumpFrames(tester);
      expect(find.text('إرسال الطلب'), findsNothing);
      expect(api.requests, isEmpty);
    });
  });

  testWidgets('long title and department fit on a narrow confirmation screen', (
    tester,
  ) async {
    final api = FakeApi();
    final longTitle = List.filled(
      80,
      'A very detailed request title',
    ).join(' ');
    final longDepartment = List.filled(
      80,
      'Student support department',
    ).join(' ');
    final payload = confirmPayload()
      ..['title'] = longTitle
      ..['department_name'] = longDepartment;

    await openConfirm(
      tester,
      api,
      payload: payload,
      size: const Size(360, 640),
      (_) async {
        expectNoException(tester);
        await tapText(tester, 'متابعة الإرسال');
        await pumpFrames(tester);
        expectNoException(tester);
        expect(find.text('تأكيد الإرسال'), findsOneWidget);
      },
    );
  });
}
