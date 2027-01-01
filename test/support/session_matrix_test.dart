// Problems 1, 2 and 4 applied to EVERY screen that loads data when opened:
//   * 401 => token cleared + /login          * no stored token => /login, no API call
//   * 500 / offline never clear the session  * contract headers + base URL + language
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'core.dart';
import 'fixtures.dart';
import 'harness.dart';
import 'screens.dart';

class _Case {
  const _Case(
    this.name,
    this.build,
    this.method,
    this.path,
    this.ok, {
    this.args,
  });
  final String name;
  final Widget Function() build;
  final String method;
  final String path;
  final Object ok;
  final Object? args;
}

final _cases = <_Case>[
  _Case('profile', () => const ProfileScreen(), 'GET', '/user', userJson()),
  _Case(
    'edit_profile',
    () => const EditProfileScreen(),
    'GET',
    '/user',
    userJson(),
  ),
  _Case(
    'my_requests',
    () => const MyRequestsScreen(),
    'GET',
    '/requests',
    listPage([]),
  ),
  _Case(
    'request_details',
    () => const RequestDetailsScreen(),
    'GET',
    '/requests/123',
    requestDetail(),
    args: '123',
  ),
  _Case(
    'clarification',
    () => const ClarificationScreen(),
    'GET',
    '/departments',
    departmentsJson(),
  ),
];

Future<void> open(
  WidgetTester tester,
  FakeApi api,
  _Case c,
  Future<void> Function(RouteLog log) body, {
  String? token = 'tok',
}) => withApi(api, () async {
  final log = await launch(tester, c.build(), arguments: c.args, token: token);
  await tester.pump(const Duration(milliseconds: 500));
  await pumpFrames(tester);
  await body(log);
});

void main() {
  tearDown(() => Api.language = 'ar');

  for (final c in _cases) {
    group(c.name, () {
      testWidgets('401 clears the token and routes to /login (§10)', (
        tester,
      ) async {
        final api = FakeApi()
          ..reply(
            c.method,
            c.path,
            401,
            errorJson('unauthenticated', 'Unauthenticated.'),
          );
        await open(tester, api, c, (log) async => expectLoggedOut(log));
      });

      testWidgets('no stored token => /login and no API call', (tester) async {
        final api = FakeApi()..reply(c.method, c.path, 200, c.ok);
        await open(tester, api, c, token: null, (log) async {
          expect(log.top, '/login');
          expect(api.requests, isEmpty);
        });
      });

      testWidgets('500 keeps the session', (tester) async {
        final api = FakeApi()
          ..reply(c.method, c.path, 500, errorJson('server_error', 'Oops'));
        await open(tester, api, c, (log) async {
          expectNoException(tester);
          expect(await storedToken(), 'tok');
          expect(log.top, '/under_test');
        });
      });

      testWidgets('offline keeps the session', (tester) async {
        final api = FakeApi()..networkDown(c.method, c.path);
        await open(tester, api, c, (log) async {
          expectNoException(tester);
          expect(await storedToken(), 'tok');
          expect(log.top, '/under_test');
        });
      });

      testWidgets(
        'success: contract headers and requests go to ApiConfig.baseUrl',
        (tester) async {
          final api = FakeApi()..reply(c.method, c.path, 200, c.ok);
          await open(tester, api, c, (_) async {
            expect(
              api.requests,
              isNotEmpty,
              reason: '${c.name} should call ${c.path} on open',
            );
            expectContractHeaders(api);
            for (final r in api.requests) {
              expect(r.url.toString(), startsWith(ApiConfig.baseUrl));
            }
          });
        },
      );

      testWidgets('Accept-Language follows Api.language', (tester) async {
        Api.language = 'en';
        final api = FakeApi()..reply(c.method, c.path, 200, c.ok);
        await open(tester, api, c, (_) async {
          expect(api.requests, isNotEmpty);
          for (final r in api.requests) {
            expect(r.header('accept-language'), 'en', reason: '$r');
          }
        });
      });
    });
  }

  group('splash', () {
    Future<void> splash(
      WidgetTester t,
      FakeApi api,
      String? token,
      Future<void> Function(RouteLog) body,
    ) => withApi(api, () async {
      final log = await launch(t, const SplashScreen(), token: token);
      await t.pump(const Duration(milliseconds: 1600));
      await pumpFrames(t);
      await body(log);
    });

    testWidgets('401 => token cleared and /login', (tester) async {
      final api = FakeApi()
        ..reply(
          'GET',
          '/user',
          401,
          errorJson('unauthenticated', 'Unauthenticated.'),
        );
      await splash(tester, api, 'tok', (log) async => expectLoggedOut(log));
    });

    testWidgets('500 => token kept and the app continues to /home', (
      tester,
    ) async {
      final api = FakeApi()
        ..reply('GET', '/user', 500, errorJson('server_error', 'Oops'));
      await splash(tester, api, 'tok', (log) async {
        expect(await storedToken(), 'tok');
        expect(log.top, '/home');
      });
    });

    testWidgets('offline => token kept and the app continues to /home', (
      tester,
    ) async {
      final api = FakeApi()..networkDown('GET', '/user');
      await splash(tester, api, 'tok', (log) async {
        expect(await storedToken(), 'tok');
        expect(log.top, '/home');
      });
    });

    testWidgets('uses the contract headers and ApiConfig.baseUrl', (
      tester,
    ) async {
      final api = FakeApi()..reply('GET', '/user', 200, userJson());
      await splash(tester, api, 'tok', (log) async {
        expect(log.top, '/home');
        expectContractHeaders(api);
        expect(
          api.requests.single.url.toString(),
          startsWith(ApiConfig.baseUrl),
        );
      });
    });
  });

  group('language (Problem 2, display side)', () {
    testWidgets(
      'clarification shows the English department name when Api.language is en',
      (tester) async {
        Api.language = 'en';
        final api = FakeApi()
          ..reply('GET', '/departments', 200, departmentsJson());
        await withApi(api, () async {
          await launch(tester, const ClarificationScreen(), token: 'tok');
          await pumpFrames(tester, frames: 8);
          expectNoException(tester);
          expect(find.text('IT Support'), findsOneWidget);
          expect(find.text('الدعم التقني'), findsNothing);
        });
      },
    );
  });
}
