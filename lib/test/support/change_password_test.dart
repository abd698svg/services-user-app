// Covers: sign-out after 204, no extra client-side rules, per-field errors, 401, 429.
// Field order assumed: 0 = current, 1 = new, 2 = confirmation.
import 'package:flutter_test/flutter_test.dart';

import 'support/fixtures.dart';
import 'support/harness.dart';
import 'support/screens.dart';

Future<void> openScreen(
  WidgetTester tester,
  FakeApi api,
  Future<void> Function(RouteLog log) body,
) =>
    withApi(api, () async {
      final log = await launch(tester, const ChangePasswordScreen(), token: 'tok');
      await pumpFrames(tester);
      await body(log);
    });

Future<void> fillAndSubmit(WidgetTester tester,
    {String current = 'OldPass#1', String next = 'NewPass#2', String? confirm}) async {
  await enterField(tester, 0, current);
  await enterField(tester, 1, next);
  await enterField(tester, 2, confirm ?? next);
  await tapText(tester, 'تحديث كلمة المرور');
  await pumpFrames(tester);
}

void main() {
  testWidgets('sends the contract body keys', (tester) async {
    final api = FakeApi()..reply('PUT', '/user/password', 204);
    await openScreen(tester, api, (_) async {
      await fillAndSubmit(tester);
      final call = api.calls('PUT', '/user/password').single;
      expect(call.json, {
        'current_password': 'OldPass#1',
        'password': 'NewPass#2',
        'password_confirmation': 'NewPass#2',
      });
      expectContractHeaders(api);
    });
  });

  testWidgets('204 => token cleared AND user lands on /login with nothing behind it (§3)',
      (tester) async {
    final api = FakeApi()..reply('PUT', '/user/password', 204);
    await openScreen(tester, api, (log) async {
      await fillAndSubmit(tester);
      // If you show a success dialog first, dismiss it.
      if (find.text('حسناً').evaluate().isNotEmpty) {
        await tapText(tester, 'حسناً');
        await pumpFrames(tester);
      }
      expectNoException(tester);
      expect(await storedToken(), isNull, reason: 'all tokens are revoked server-side');
      expect(log.top, '/login');
      expect(log.stack.contains('/under_test'), isFalse,
          reason: 'use pushNamedAndRemoveUntil so Back cannot return to the app');
      expect(log.stack.contains('/base'), isFalse);
    });
  });

  testWidgets('client does NOT enforce its own length rule (server decides)', (tester) async {
    final api = FakeApi()..reply('PUT', '/user/password', 204);
    await openScreen(tester, api, (_) async {
      await fillAndSubmit(tester, current: 'old', next: 'abc', confirm: 'abc');
      expect(api.calls('PUT', '/user/password'), hasLength(1),
          reason: 'only "filled" and "matches confirmation" are client checks');
    });
  });

  testWidgets('client does NOT block new == current (server decides)', (tester) async {
    final api = FakeApi()..reply('PUT', '/user/password', 204);
    await openScreen(tester, api, (_) async {
      await fillAndSubmit(tester, current: 'SamePass#1', next: 'SamePass#1');
      expect(api.calls('PUT', '/user/password'), hasLength(1));
    });
  });

  testWidgets('confirmation mismatch sends nothing', (tester) async {
    final api = FakeApi()..reply('PUT', '/user/password', 204);
    await openScreen(tester, api, (_) async {
      await fillAndSubmit(tester, next: 'NewPass#2', confirm: 'Different#3');
      expect(api.calls('PUT', '/user/password'), isEmpty);
    });
  });

  testWidgets('empty fields send nothing', (tester) async {
    final api = FakeApi()..reply('PUT', '/user/password', 204);
    await openScreen(tester, api, (_) async {
      await tapText(tester, 'تحديث كلمة المرور');
      await pumpFrames(tester);
      expect(api.calls('PUT', '/user/password'), isEmpty);
    });
  });

  testWidgets('422 messages appear UNDER their fields (§10)', (tester) async {
    const wrongCurrent = 'كلمة المرور الحالية غير صحيحة.';
    const weakNew = 'كلمة المرور الجديدة ضعيفة جداً.';
    final api = FakeApi()
      ..reply(
        'PUT',
        '/user/password',
        422,
        errorJson('validation_failed', 'Invalid.', {
          'current_password': [wrongCurrent],
          'password': [weakNew],
        }),
      );
    await openScreen(tester, api, (_) async {
      await fillAndSubmit(tester);
      expectErrorUnderField(0, wrongCurrent);
      expectErrorUnderField(1, weakNew);
    });
  });

  testWidgets('a 401 clears the token and routes to /login (§10)', (tester) async {
    final api = FakeApi()
      ..reply('PUT', '/user/password', 401, errorJson('unauthenticated', 'Unauthenticated.'));
    await openScreen(tester, api, (log) async {
      await fillAndSubmit(tester);
      await expectLoggedOut(log);
    });
  });

  testWidgets('429 surfaces the Retry-After seconds (§7)', (tester) async {
    final api = FakeApi()
      ..reply('PUT', '/user/password', 429, errorJson('too_many_requests', 'Slow down.'),
          {'retry-after': '42'});
    await openScreen(tester, api, (_) async {
      await fillAndSubmit(tester);
      expect(find.textContaining('42'), findsWidgets);
    });
  });
}
