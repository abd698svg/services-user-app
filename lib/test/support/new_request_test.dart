// Covers: Idempotency-Key lifecycle (§5), body shape, per-field errors, 429, success route.
// Field order assumed: 0 = title, 1 = description, 2 = location.
import 'package:flutter_test/flutter_test.dart';

import 'support/fixtures.dart';
import 'support/harness.dart';
import 'support/screens.dart';

final _uuid = RegExp(
    r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$');

FakeApi baseApi() => FakeApi()..reply('GET', '/departments', 200, departmentsJson());

Future<void> openForm(
  WidgetTester tester,
  FakeApi api,
  Future<void> Function(RouteLog log) body,
) =>
    withApi(api, () async {
      final log = await launch(tester, const NewRequestScreen(), token: 'tok');
      await tester.pump(const Duration(milliseconds: 500)); // departments + AI stub delay
      await pumpFrames(tester);
      await enterField(tester, 0, 'Wi-Fi is down');
      await enterField(tester, 1, 'No connection in the library since this morning.');
      await tapText(tester, 'الدعم التقني');
      await body(log);
    });

Future<void> submit(WidgetTester tester) async {
  await tapText(tester, 'متابعة');
  await pumpFrames(tester);
}

void main() {
  testWidgets('POST body follows the contract; empty location is null', (tester) async {
    final api = baseApi()..reply('POST', '/requests', 201, createdRequest());
    await openForm(tester, api, (_) async {
      await submit(tester);
      final call = api.calls('POST', '/requests').single;
      expect(call.json['title'], 'Wi-Fi is down');
      expect(call.json['description'], 'No connection in the library since this morning.');
      expect(call.json['department_id'], 1);
      expect(call.json['location'], isNull);
      expect(call.json.containsKey('name'), isFalse);
      expectContractHeaders(api);
    });
  });

  testWidgets('sends an Idempotency-Key that is a UUID', (tester) async {
    final api = baseApi()..reply('POST', '/requests', 201, createdRequest());
    await openForm(tester, api, (_) async {
      await submit(tester);
      final key = api.calls('POST', '/requests').single.header('idempotency-key');
      expect(key, isNotNull);
      expect(_uuid.hasMatch(key!), isTrue, reason: 'got "$key"');
    });
  });

  testWidgets('retrying the SAME payload reuses the key', (tester) async {
    final api = baseApi()
      ..replaySequence('POST', '/requests', [
        (_) => jsonResponse(500, errorJson('server_error', 'Oops')),
        (_) => jsonResponse(201, createdRequest()),
      ]);
    await openForm(tester, api, (_) async {
      await submit(tester);
      await submit(tester);
      final calls = api.calls('POST', '/requests');
      expect(calls, hasLength(2));
      expect(calls[1].header('idempotency-key'), calls[0].header('idempotency-key'));
    });
  });

  testWidgets('editing any field after a failure generates a NEW key', (tester) async {
    final api = baseApi()
      ..replaySequence('POST', '/requests', [
        (_) => jsonResponse(500, errorJson('server_error', 'Oops')),
        (_) => jsonResponse(201, createdRequest()),
      ]);
    await openForm(tester, api, (_) async {
      await submit(tester);
      await enterField(tester, 0, 'Wi-Fi is down (building B)');
      await submit(tester);
      final calls = api.calls('POST', '/requests');
      expect(calls, hasLength(2));
      expect(calls[1].header('idempotency-key'), isNot(calls[0].header('idempotency-key')),
          reason: 'same key + different payload => 409 idempotency_key_reused');
    });
  });

  testWidgets('201 and a 200 replay both succeed and go to /my_requests', (tester) async {
    for (final status in [201, 200]) {
      final api = baseApi()..reply('POST', '/requests', status, createdRequest());
      await openForm(tester, api, (log) async {
        await submit(tester);
        expect(log.top, '/my_requests');
      });
    }
  });

  testWidgets('422 errors.title appears UNDER the title field (§10)', (tester) async {
    const msg = 'عنوان الطلب قصير جداً.';
    final api = baseApi()
      ..reply('POST', '/requests', 422,
          errorJson('validation_failed', 'Invalid.', {'title': [msg]}));
    await openForm(tester, api, (_) async {
      await submit(tester);
      expectErrorUnderField(0, msg);
    });
  });

  testWidgets('a 401 clears the token and routes to /login', (tester) async {
    final api = baseApi()
      ..reply('POST', '/requests', 401, errorJson('unauthenticated', 'Unauthenticated.'));
    await openForm(tester, api, (log) async {
      await submit(tester);
      await expectLoggedOut(log);
    });
  });

  testWidgets('429 surfaces the Retry-After seconds', (tester) async {
    final api = baseApi()
      ..reply('POST', '/requests', 429, errorJson('too_many_requests', 'Slow down.'),
          {'retry-after': '37'});
    await openForm(tester, api, (_) async {
      await submit(tester);
      expect(find.textContaining('37'), findsWidgets);
    });
  });
}
