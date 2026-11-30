// Covers splash + profile session rules: ONLY a 401 clears the token (§10).
// A 500 or an offline phone must not log the student out.
import 'package:flutter_test/flutter_test.dart';

import 'support/fixtures.dart';
import 'support/harness.dart';
import 'support/screens.dart';

/// Splash waits 1.5 s before checking the token.
Future<RouteLog> openSplash(WidgetTester tester, {String? token = 'tok'}) async {
  final log = await launch(tester, const SplashScreen(), token: token);
  await tester.pump(const Duration(milliseconds: 1600));
  await pumpFrames(tester);
  return log;
}

Future<RouteLog> openProfile(WidgetTester tester) async {
  final log = await launch(tester, const ProfileScreen(), token: 'tok');
  await pumpFrames(tester);
  return log;
}

void main() {
  group('splash', () {
    testWidgets('valid token => /home', (tester) async {
      final api = FakeApi()..reply('GET', '/user', 200, userJson());
      await withApi(api, () async {
        final log = await openSplash(tester);
        expect(log.top, '/home');
        expect(await storedToken(), 'tok');
        expectContractHeaders(api);
      });
    });

    testWidgets('no token => /login without calling the API', (tester) async {
      final api = FakeApi();
      await withApi(api, () async {
        final log = await openSplash(tester, token: null);
        expect(log.top, '/login');
        expect(api.requests, isEmpty);
      });
    });

    testWidgets('401 => token cleared and /login', (tester) async {
      final api = FakeApi()
        ..reply('GET', '/user', 401, errorJson('unauthenticated', 'Unauthenticated.'));
      await withApi(api, () async => expectLoggedOut(await openSplash(tester)));
    });

    testWidgets('500 keeps the token', (tester) async {
      final api = FakeApi()..reply('GET', '/user', 500, errorJson('server_error', 'Oops'));
      await withApi(api, () async {
        await openSplash(tester);
        expect(await storedToken(), 'tok', reason: 'a server error is not a logout');
      });
    });

    testWidgets('offline keeps the token', (tester) async {
      final api = FakeApi()..networkDown('GET', '/user');
      await withApi(api, () async {
        await openSplash(tester);
        expect(await storedToken(), 'tok', reason: 'being offline is not a logout');
      });
    });
  });

  group('profile', () {
    testWidgets('shows the data returned by GET /user', (tester) async {
      final api = FakeApi()..reply('GET', '/user', 200, userJson());
      await withApi(api, () async {
        await openProfile(tester);
        expectNoException(tester);
        expect(find.text('Student Example'), findsWidgets);
        expect(find.text('other.student@ypu.edu.sy'), findsWidgets);
        expect(find.text('20259999'), findsWidgets);
      });
    });

    testWidgets('401 => token cleared and /login', (tester) async {
      final api = FakeApi()
        ..reply('GET', '/user', 401, errorJson('unauthenticated', 'Unauthenticated.'));
      await withApi(api, () async => expectLoggedOut(await openProfile(tester)));
    });

    testWidgets('500 keeps the token and stays on the screen', (tester) async {
      final api = FakeApi()..reply('GET', '/user', 500, errorJson('server_error', 'Oops'));
      await withApi(api, () async {
        final log = await openProfile(tester);
        expect(await storedToken(), 'tok');
        expect(log.top, isNot('/login'));
      });
    });

    testWidgets('offline keeps the token and stays on the screen', (tester) async {
      final api = FakeApi()..networkDown('GET', '/user');
      await withApi(api, () async {
        final log = await openProfile(tester);
        expect(await storedToken(), 'tok');
        expect(log.top, isNot('/login'));
      });
    });
  });
}
