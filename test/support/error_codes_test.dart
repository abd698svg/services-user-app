// Problem 3: screens branch on the stable `code` and show LOCAL text.
// Every response below carries a sentinel `message`; it must never reach the UI
// for a known code.
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fixtures.dart';
import 'harness.dart';
import 'screens.dart';

const leak = 'SERVER_MESSAGE_MUST_NOT_BE_SHOWN';

Future<void> onScreen(
  WidgetTester tester,
  FakeApi api,
  Widget screen,
  Future<void> Function(RouteLog log) body, {
  Object? args,
  String? token = 'tok',
}) =>
    withApi(api, () async {
      final log = await launch(tester, screen, arguments: args, token: token);
      await tester.pump(const Duration(milliseconds: 500));
      await pumpFrames(tester);
      await body(log);
    });

void expectNoLeak() =>
    expect(find.textContaining(leak), findsNothing, reason: 'server `message` text reached the UI');

/// status -> code pairs the contract defines for non-401, non-422 failures.
const _failures = {
  403: 'forbidden',
  404: 'not_found',
  429: 'too_many_requests',
  500: 'server_error',
};

void main() {
  group('request details', () {
    for (final e in _failures.entries) {
      testWidgets('${e.key} ${e.value}: local error state, no server message', (tester) async {
        final api = FakeApi()
          ..reply('GET', '/requests/123', e.key, errorJson(e.value, leak), {'retry-after': '5'});
        await onScreen(tester, api, const RequestDetailsScreen(), args: '123', (log) async {
          expectNoException(tester);
          expectNoLeak();
          expect(find.text('تعذر تحميل تفاصيل الطلب'), findsOneWidget);
          expect(await storedToken(), 'tok');
        });
      });
    }
  });

  group('my requests', () {
    for (final e in _failures.entries) {
      testWidgets('${e.key} ${e.value}: retry state, no server message', (tester) async {
        final api = FakeApi()
          ..reply('GET', '/requests', e.key, errorJson(e.value, leak), {'retry-after': '5'});
        await onScreen(tester, api, const MyRequestsScreen(), (_) async {
          expectNoException(tester);
          expectNoLeak();
          expect(find.text('إعادة المحاولة'), findsOneWidget);
        });
      });
    }
  });

  group('login', () {
    Future<void> submit(WidgetTester t) async {
      await enterField(t, 0, 'student@ypu.edu.sy');
      await enterField(t, 1, 'Secret#123');
      await tapText(t, 'تسجيل الدخول');
      await pumpFrames(t);
    }

    const cases = {
      401: 'invalid_credentials',
      403: 'forbidden',
      429: 'too_many_requests',
      500: 'server_error',
    };
    for (final e in cases.entries) {
      testWidgets('${e.key} ${e.value}: local text, no server message', (tester) async {
        final api = FakeApi()
          ..reply('POST', '/login', e.key, errorJson(e.value, leak), {'retry-after': '42'});
        await onScreen(tester, api, const LoginScreen(), token: null, (log) async {
          await submit(tester);
          expectNoException(tester);
          expectNoLeak();
          expect(log.top, '/under_test');
          if (e.key == 429) expect(find.textContaining('42'), findsWidgets);
        });
      });
    }
  });

  group('change password', () {
    Future<void> submit(WidgetTester t) async {
      await enterField(t, 0, 'OldPass#1');
      await enterField(t, 1, 'NewPass#2');
      await enterField(t, 2, 'NewPass#2');
      await tapText(t, 'تحديث كلمة المرور');
      await pumpFrames(t);
    }

    for (final e in {403: 'forbidden', 429: 'too_many_requests', 500: 'server_error'}.entries) {
      testWidgets('${e.key} ${e.value}: local text, no server message, session kept',
          (tester) async {
        final api = FakeApi()
          ..reply('PUT', '/user/password', e.key, errorJson(e.value, leak), {'retry-after': '42'});
        await onScreen(tester, api, const ChangePasswordScreen(), (log) async {
          await submit(tester);
          expectNoException(tester);
          expectNoLeak();
          expect(await storedToken(), 'tok');
          expect(log.top, '/under_test');
          if (e.key == 429) expect(find.textContaining('42'), findsWidgets);
        });
      });
    }
  });

  group('edit profile', () {
    for (final e in {403: 'forbidden', 429: 'too_many_requests', 500: 'server_error'}.entries) {
      testWidgets('${e.key} ${e.value}: local text, no server message, session kept',
          (tester) async {
        final api = FakeApi()
          ..reply('GET', '/user', 200, userJson())
          ..reply('PATCH', '/user', e.key, errorJson(e.value, leak), {'retry-after': '42'});
        await onScreen(tester, api, const EditProfileScreen(), (log) async {
          await enterField(tester, 0, 'اسم جديد');
          await tapText(tester, 'حفظ التغييرات');
          await pumpFrames(tester);
          expectNoException(tester);
          expectNoLeak();
          expect(await storedToken(), 'tok');
          expect(log.top, '/under_test');
        });
      });
    }
  });

  // Since v1.4 only Confirm submission posts /requests (docs/request-flow.md).
  // idempotency_key_reused is a 422 in the contract (§5, §7), not a 409.
  group('confirm submission', () {
    Future<void> send(WidgetTester t) async {
      await tapText(t, 'متابعة الإرسال');
      await pumpFrames(t);
      await tapText(t, 'إرسال الطلب');
      await pumpFrames(t);
    }

    for (final e in {
      403: 'forbidden',
      422: 'idempotency_key_reused',
      429: 'too_many_requests',
      500: 'server_error',
    }.entries) {
      testWidgets('${e.key} ${e.value}: local text, no server message, session kept',
          (tester) async {
        final api = FakeApi()
          ..reply('POST', '/requests', e.key, errorJson(e.value, leak), {'retry-after': '37'});
        await onScreen(tester, api, const ConfirmSubmissionScreen(), args: confirmPayload(),
            (log) async {
          await send(tester);
          expectNoException(tester);
          expectNoLeak();
          expect(await storedToken(), 'tok');
          expect(log.top, '/under_test');
          if (e.key == 429) expect(find.textContaining('37'), findsWidgets);
        });
      });
    }

    testWidgets('422 idempotency_key_reused: the next submit uses a FRESH key', (tester) async {
      final api = FakeApi()
        ..replySequence('POST', '/requests', [
          (_) => jsonResponse(422, errorJson('idempotency_key_reused', leak)),
          (_) => jsonResponse(201, createdRequest()),
        ]);
      await onScreen(tester, api, const ConfirmSubmissionScreen(), args: confirmPayload(),
          (_) async {
        await send(tester);
        await send(tester);
        final calls = api.calls('POST', '/requests');
        expect(calls, hasLength(2));
        expect(calls[1].header('idempotency-key'), isNot(calls[0].header('idempotency-key')));
      });
    });
  });
}
