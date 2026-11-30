// Unit tests for lib/core/api.dart  (Problems 1, 2, 3, 4 at the helper level).
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

import 'support/core.dart';
import 'support/fixtures.dart';
import 'support/harness.dart';

void main() {
  setUp(() {
    Api.language = 'ar';
    FlutterSecureStorage.setMockInitialValues({tokenKey: 'tok'});
  });
  tearDown(() => Api.language = 'ar');

  group('base URL (Problem 1)', () {
    test('is one well-formed constant ending in /api', () {
      expect(ApiConfig.baseUrl, startsWith('http'));
      expect(ApiConfig.baseUrl, endsWith('/api'), reason: 'contract §1: base already ends in /api');
    });

    test('uri() appends the path to the base URL', () {
      expect(Api.uri('/requests').toString(), '${ApiConfig.baseUrl}/requests');
    });

    test('uri() merges query parameters', () {
      final u = Api.uri('/requests', {'page': '2', 'group': 'active'});
      expect(u.queryParameters, {'page': '2', 'group': 'active'});
      expect(u.path, endsWith('/requests'));
    });

    test('every request really goes to ApiConfig.baseUrl', () async {
      final api = FakeApi()..reply('GET', '/user', 200, userJson());
      await withApi(api, () => Api.get('/user'));
      expect(api.requests.single.url.toString(), startsWith(ApiConfig.baseUrl));
    });
  });

  group('headers (Problem 2)', () {
    test('authenticated GET sends Accept, Accept-Language and Bearer', () async {
      final api = FakeApi()..reply('GET', '/user', 200, userJson());
      await withApi(api, () => Api.get('/user'));
      final r = api.requests.single;
      expect(r.header('accept'), 'application/json');
      expect(r.header('accept-language'), 'ar');
      expect(r.header('authorization'), 'Bearer tok');
      expect(r.header('content-type'), isNull, reason: 'no body => no Content-Type');
    });

    test('Accept-Language follows Api.language', () async {
      final api = FakeApi()..reply('GET', '/user', 200, userJson());
      Api.language = 'en';
      await withApi(api, () => Api.get('/user'));
      expect(api.requests.single.header('accept-language'), 'en');
    });

    test('a body adds Content-Type: application/json and is JSON encoded', () async {
      final api = FakeApi()..reply('POST', '/requests', 201, createdRequest());
      await withApi(api, () => Api.post('/requests', body: {'title': 'عنوان'}));
      final r = api.requests.single;
      expect(r.header('content-type'), contains('application/json'));
      expect(r.json, {'title': 'عنوان'});
    });

    test('auth:false never sends Authorization, even if a token is stored', () async {
      final api = FakeApi()..reply('POST', '/login', 200, {'token': 't'});
      await withApi(api, () => Api.post('/login', body: {'email': 'a'}, auth: false));
      expect(api.requests.single.header('authorization'), isNull);
    });

    test('extra headers (Idempotency-Key) pass through', () async {
      final api = FakeApi()..reply('POST', '/requests', 201, createdRequest());
      await withApi(api, () => Api.post('/requests', body: {}, headers: {'Idempotency-Key': 'abc'}));
      expect(api.requests.single.header('idempotency-key'), 'abc');
    });

    test('PUT and PATCH use the right verbs', () async {
      final api = FakeApi()
        ..reply('PUT', '/user/password', 204)
        ..reply('PATCH', '/user', 200, userJson());
      await withApi(api, () async {
        await Api.put('/user/password', body: {});
        await Api.patch('/user', body: {});
      });
      expect(api.requests.map((r) => r.method), ['PUT', 'PATCH']);
    });
  });

  group('no token', () {
    test('an authenticated call throws SessionExpired and sends nothing', () async {
      FlutterSecureStorage.setMockInitialValues({});
      final api = FakeApi()..reply('GET', '/user', 200, userJson());
      await withApi(api, () async {
        await expectLater(Api.get('/user'), throwsA(isA<SessionExpired>()));
      });
      expect(api.requests, isEmpty);
    });

    test('auth:false still works without a token', () async {
      FlutterSecureStorage.setMockInitialValues({});
      final api = FakeApi()..reply('POST', '/login', 200, {'token': 't'});
      await withApi(api, () => Api.post('/login', body: {}, auth: false));
      expect(api.requests, hasLength(1));
    });
  });

  group('token storage', () {
    test('save / read / clear round-trip', () async {
      await Api.saveToken('new');
      expect(await Api.readToken(), 'new');
      await Api.clearToken();
      expect(await Api.readToken(), isNull);
    });
  });

  group('response helpers (Problem 3)', () {
    test('decode reads UTF-8 Arabic even without a charset header', () {
      final r = http.Response.bytes(utf8.encode('{"message":"مرحبا"}'), 200);
      expect(Api.decode(r)['message'], 'مرحبا');
    });

    test('decode returns {} for invalid JSON, empty body and non-objects', () {
      expect(Api.decode(http.Response('not json', 500)), isEmpty);
      expect(Api.decode(http.Response('', 204)), isEmpty);
      expect(Api.decode(http.Response('[1,2]', 200)), isEmpty);
    });

    test('errorCode returns the stable code, never the message', () {
      final r = jsonResponse(403, errorJson('forbidden', 'Some English text'));
      expect(Api.errorCode(r), 'forbidden');
      expect(Api.errorCode(http.Response('oops', 500)), isNull);
    });

    test('retryAfterSeconds parses the header', () {
      expect(Api.retryAfterSeconds(http.Response('', 429, headers: {'retry-after': '42'})), 42);
      expect(Api.retryAfterSeconds(http.Response('', 429)), isNull);
      expect(Api.retryAfterSeconds(http.Response('', 429, headers: {'retry-after': 'soon'})), isNull);
    });
  });

  group('session handling (Problem 4)', () {
    late BuildContext ctx;

    Future<RouteLog> mount(WidgetTester tester) => launch(
          tester,
          Builder(builder: (c) {
            ctx = c;
            return const SizedBox();
          }),
          token: 'tok',
        );

    testWidgets('handleUnauthorized(401) => true, token cleared, stack replaced by /login',
        (tester) async {
      final log = await mount(tester);
      final handled = await Api.handleUnauthorized(ctx, jsonResponse(401, errorJson('unauthenticated', 'x')));
      await pumpFrames(tester);
      expect(handled, isTrue);
      expect(await storedToken(), isNull);
      expect(log.top, '/login');
      expect(log.stack, ['/login'], reason: 'Back must not return to the app');
    });

    for (final status in [200, 201, 204, 403, 404, 422, 429, 500]) {
      testWidgets('handleUnauthorized($status) => false and the session is untouched', (tester) async {
        final log = await mount(tester);
        final handled = await Api.handleUnauthorized(ctx, jsonResponse(status, {'code': 'x'}));
        await pumpFrames(tester);
        expect(handled, isFalse);
        expect(await storedToken(), 'tok');
        expect(log.top, '/under_test');
      });
    }

    testWidgets('expireSession clears the token and shows /login', (tester) async {
      final log = await mount(tester);
      await Api.expireSession(ctx);
      await pumpFrames(tester);
      expect(await storedToken(), isNull);
      expect(log.top, '/login');
    });
  });
}
