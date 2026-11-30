// Covers: read-only fields come from GET /user, 255 cap, PATCH body, per-field errors, 401.
// Assumes the name field is the FIRST TextFormField on the screen.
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
      final log = await launch(tester, const EditProfileScreen(), token: 'tok');
      await pumpFrames(tester);
      await body(log);
    });

FakeApi baseApi() => FakeApi()..reply('GET', '/user', 200, userJson());

void main() {
  testWidgets('student id and email come from GET /user, not constants', (tester) async {
    await openScreen(tester, baseApi(), (_) async {
      expectNoException(tester);
      expect(find.text('20259999'), findsOneWidget);
      expect(find.text('other.student@ypu.edu.sy'), findsOneWidget);
      expect(find.text('20231234'), findsNothing);
      expect(find.text('student@ypu.edu.sy'), findsNothing);
    });
  });

  testWidgets('PATCH sends exactly {full_name} (trimmed)', (tester) async {
    final api = baseApi()..reply('PATCH', '/user', 200, userJson(name: 'اسم جديد'));
    await openScreen(tester, api, (_) async {
      await enterField(tester, 0, '  اسم جديد  ');
      await tapText(tester, 'حفظ التغييرات');
      await pumpFrames(tester);
      final call = api.calls('PATCH', '/user').single;
      expect(call.json, {'full_name': 'اسم جديد'});
      expectContractHeaders(api);
    });
  });

  testWidgets('a 150-character name is accepted by the client (server limit is 255)',
      (tester) async {
    final api = baseApi()..reply('PATCH', '/user', 200, userJson());
    await openScreen(tester, api, (_) async {
      await enterField(tester, 0, 'ا' * 150);
      await tapText(tester, 'حفظ التغييرات');
      await pumpFrames(tester);
      expect(api.calls('PATCH', '/user'), hasLength(1),
          reason: 'the old 100-character client cap must be gone');
    });
  });

  testWidgets('422 errors.full_name appears UNDER the field (§10)', (tester) async {
    const msg = 'الاسم الكامل غير صالح.';
    final api = baseApi()
      ..reply('PATCH', '/user', 422,
          errorJson('validation_failed', 'Invalid.', {'full_name': [msg]}));
    await openScreen(tester, api, (_) async {
      await enterField(tester, 0, 'اسم جديد');
      await tapText(tester, 'حفظ التغييرات');
      await pumpFrames(tester);
      expectErrorUnderField(0, msg);
    });
  });

  testWidgets('401 on PATCH clears the token and routes to /login', (tester) async {
    final api = baseApi()
      ..reply('PATCH', '/user', 401, errorJson('unauthenticated', 'Unauthenticated.'));
    await openScreen(tester, api, (log) async {
      await enterField(tester, 0, 'اسم جديد');
      await tapText(tester, 'حفظ التغييرات');
      await pumpFrames(tester);
      await expectLoggedOut(log);
    });
  });

  testWidgets('401 on the initial GET /user clears the token and routes to /login',
      (tester) async {
    final api = FakeApi()
      ..reply('GET', '/user', 401, errorJson('unauthenticated', 'Unauthenticated.'));
    await openScreen(tester, api, (log) async => expectLoggedOut(log));
  });
}
