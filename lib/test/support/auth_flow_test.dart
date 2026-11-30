// Login, register and logout after the refactor.
// Login: email=0 password=1.  Register: full_name=0 student_id=1 email=2 password=3 confirm=4.
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fixtures.dart';
import 'support/harness.dart';
import 'support/screens.dart';

Future<void> onScreen(
  WidgetTester tester,
  FakeApi api,
  Widget screen,
  Future<void> Function(RouteLog log) body, {
  String? token,
}) =>
    withApi(api, () async {
      final log = await launch(tester, screen, token: token);
      await pumpFrames(tester);
      await body(log);
    });

const _loginOk = {
  'token': 'new-token',
  'user': {'id': 7, 'full_name': 'Student', 'email': 'student@ypu.edu.sy', 'role': 'student'},
};

Future<void> submitLogin(WidgetTester t,
    {String email = 'student@ypu.edu.sy', String password = 'Secret#123'}) async {
  await enterField(t, 0, email);
  await enterField(t, 1, password);
  await tapText(t, 'تسجيل الدخول');
  await pumpFrames(t);
}

Future<void> submitRegister(WidgetTester t,
    {String password = 'Secret#123', String? confirm, String email = 'ahmad@ypu.edu.sy'}) async {
  await enterField(t, 0, 'أحمد علي');
  await enterField(t, 1, '20251234');
  await enterField(t, 2, email);
  await enterField(t, 3, password);
  await enterField(t, 4, confirm ?? password);
  await tapText(t, 'إنشاء الحساب');
  await pumpFrames(t);
}

void main() {
  group('login', () {
    testWidgets('POST /login sends {email,password}, no Bearer, standard headers', (tester) async {
      final api = FakeApi()..reply('POST', '/login', 200, _loginOk);
      await onScreen(tester, api, const LoginScreen(), (_) async {
        await submitLogin(tester);
        final r = api.calls('POST', '/login').single;
        expect(r.json, {'email': 'student@ypu.edu.sy', 'password': 'Secret#123'});
        expect(r.header('authorization'), isNull);
        expect(r.header('accept'), 'application/json');
        expect(['ar', 'en'], contains(r.header('accept-language')));
      });
    });

    testWidgets('200 saves the token and goes to /home', (tester) async {
      final api = FakeApi()..reply('POST', '/login', 200, _loginOk);
      await onScreen(tester, api, const LoginScreen(), (log) async {
        await submitLogin(tester);
        expect(await storedToken(), 'new-token');
        expect(log.top, '/home');
      });
    });

    testWidgets('401 invalid_credentials is inline and is NOT a session expiry', (tester) async {
      // Misleading message on purpose: the screen must branch on the code.
      final api = FakeApi()
        ..reply('POST', '/login', 401, errorJson('invalid_credentials', 'Unauthenticated.'));
      await onScreen(tester, api, const LoginScreen(), (log) async {
        await submitLogin(tester);
        expectNoException(tester);
        expect(find.textContaining('غير صحيحة'), findsOneWidget);
        expect(log.top, '/under_test', reason: 'must stay on the login screen');
        expect(await storedToken(), isNull);
        expect(api.calls('GET', '/user'), isEmpty);
      });
    });

    testWidgets('422 errors appear under email and password (§10)', (tester) async {
      const emailMsg = 'صيغة البريد الإلكتروني غير صحيحة.';
      const passMsg = 'كلمة المرور مطلوبة.';
      final api = FakeApi()
        ..reply('POST', '/login', 422, errorJson('validation_failed', 'Invalid.', {
          'email': [emailMsg],
          'password': [passMsg],
        }));
      await onScreen(tester, api, const LoginScreen(), (_) async {
        await submitLogin(tester);
        expectErrorUnderField(0, emailMsg);
        expectErrorUnderField(1, passMsg);
      });
    });

    testWidgets('429 shows the Retry-After seconds', (tester) async {
      final api = FakeApi()
        ..reply('POST', '/login', 429, errorJson('too_many_requests', 'Slow down.'),
            {'retry-after': '42'});
      await onScreen(tester, api, const LoginScreen(), (_) async {
        await submitLogin(tester);
        expect(find.textContaining('42'), findsWidgets);
      });
    });

    testWidgets('500 and offline show an error, stay on the screen and save nothing',
        (tester) async {
      for (final down in [false, true]) {
        final api = FakeApi();
        down
            ? api.networkDown('POST', '/login')
            : api.reply('POST', '/login', 500, errorJson('server_error', 'Oops'));
        await onScreen(tester, api, const LoginScreen(), (log) async {
          await submitLogin(tester);
          expectNoException(tester);
          expect(log.top, '/under_test');
          expect(await storedToken(), isNull);
        });
      }
    });

    testWidgets('empty fields send nothing', (tester) async {
      final api = FakeApi()..reply('POST', '/login', 200, _loginOk);
      await onScreen(tester, api, const LoginScreen(), (_) async {
        await tapText(tester, 'تسجيل الدخول');
        await pumpFrames(tester);
        expect(api.calls('POST', '/login'), isEmpty);
      });
    });
  });

  group('register', () {
    testWidgets('body uses full_name (never name) and the contract keys', (tester) async {
      final api = FakeApi()..reply('POST', '/register', 201, _loginOk);
      await onScreen(tester, api, const RegisterScreen(), (_) async {
        await submitRegister(tester);
        final r = api.calls('POST', '/register').single;
        expect(r.json, {
          'full_name': 'أحمد علي',
          'student_id': '20251234',
          'email': 'ahmad@ypu.edu.sy',
          'password': 'Secret#123',
          'password_confirmation': 'Secret#123',
        });
        expect(r.json.containsKey('name'), isFalse);
        expect(r.header('authorization'), isNull);
      });
    });

    testWidgets('success saves the token and lands on /home with nothing behind it',
        (tester) async {
      final api = FakeApi()..reply('POST', '/register', 201, _loginOk);
      await onScreen(tester, api, const RegisterScreen(), (log) async {
        await submitRegister(tester);
        expect(await storedToken(), 'new-token');
        expect(log.top, '/home');
        expect(log.stack.contains('/under_test'), isFalse);
      });
    });

    testWidgets('client checks ONLY filled + match: short password and odd email are sent',
        (tester) async {
      final api = FakeApi()..reply('POST', '/register', 201, _loginOk);
      await onScreen(tester, api, const RegisterScreen(), (_) async {
        await submitRegister(tester, password: 'abc', email: 'not-an-email');
        expect(api.calls('POST', '/register'), hasLength(1),
            reason: 'min length / email format belong to the server (§2)');
      });
    });

    testWidgets('confirmation mismatch sends nothing', (tester) async {
      final api = FakeApi()..reply('POST', '/register', 201, _loginOk);
      await onScreen(tester, api, const RegisterScreen(), (_) async {
        await submitRegister(tester, confirm: 'Different#9');
        expect(api.calls('POST', '/register'), isEmpty);
      });
    });

    testWidgets('422 errors appear under their fields (§10)', (tester) async {
      const nameMsg = 'الاسم الكامل مطلوب.';
      const idMsg = 'الرقم الجامعي مستخدم مسبقاً.';
      const emailMsg = 'البريد مستخدم مسبقاً.';
      const passMsg = 'كلمة المرور ضعيفة.';
      final api = FakeApi()
        ..reply('POST', '/register', 422, errorJson('validation_failed', 'Invalid.', {
          'full_name': [nameMsg],
          'student_id': [idMsg],
          'email': [emailMsg],
          'password': [passMsg],
        }));
      await onScreen(tester, api, const RegisterScreen(), (_) async {
        await submitRegister(tester);
        expectErrorUnderField(0, nameMsg);
        expectErrorUnderField(1, idMsg);
        expectErrorUnderField(2, emailMsg);
        expectErrorUnderField(3, passMsg);
      });
    });

    testWidgets('429 shows Retry-After; 500 keeps the screen', (tester) async {
      final a = FakeApi()
        ..reply('POST', '/register', 429, errorJson('too_many_requests', 'Slow.'),
            {'retry-after': '37'});
      await onScreen(tester, a, const RegisterScreen(), (_) async {
        await submitRegister(tester);
        expect(find.textContaining('37'), findsWidgets);
      });
      final b = FakeApi()..reply('POST', '/register', 500, errorJson('server_error', 'Oops'));
      await onScreen(tester, b, const RegisterScreen(), (log) async {
        await submitRegister(tester);
        expect(log.top, '/under_test');
        expect(await storedToken(), isNull);
      });
    });
  });

  group('logout (profile)', () {
    Future<void> logout(WidgetTester t) async {
      await tapText(t, 'تسجيل الخروج'); // list tile
      await pumpFrames(t);
      await t.tap(find.text('تسجيل الخروج').last, warnIfMissed: false); // dialog button
      await pumpFrames(t, frames: 8);
    }

    for (final scenario in ['204', '500', 'offline', '401']) {
      testWidgets('logout with POST /logout => $scenario still clears the session', (tester) async {
        final api = FakeApi()..reply('GET', '/user', 200, userJson());
        switch (scenario) {
          case '204':
            api.reply('POST', '/logout', 204);
            break;
          case '500':
            api.reply('POST', '/logout', 500, errorJson('server_error', 'Oops'));
            break;
          case '401':
            api.reply('POST', '/logout', 401, errorJson('unauthenticated', 'x'));
            break;
          default:
            api.networkDown('POST', '/logout');
        }
        await onScreen(tester, api, const ProfileScreen(), token: 'tok', (log) async {
          await logout(tester);
          expect(await storedToken(), isNull);
          expect(log.top, '/login');
          expect(log.stack, ['/login']);
          expect(api.calls('POST', '/logout').single.header('authorization'), 'Bearer tok');
        });
      });
    }
  });
}
