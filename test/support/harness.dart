// Shared test harness.
//
// How it works: screens call `http.get/post/...` directly. `http.runWithClient`
// swaps the client for a MockClient for everything started inside the zone, so
// the screens run unmodified. If you introduce a shared ApiClient, keep it
// creating its client lazily (`http.Client()` per call or at first use inside
// the test zone), NOT in a static/global initialised before the test starts.
//
// Requests are matched by path RELATIVE to the API base, so the host/port you
// configure does not matter ("/api/requests/1" and "/requests/1" both match
// "/requests/1").

import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

const tokenKey = 'auth_token';

class RecordedRequest {
  RecordedRequest(this.method, this.url, this.headers, this.body);

  final String method;
  final Uri url;
  final Map<String, String> headers; // keys lower-cased
  final String body;

  String get path => url.path.startsWith('/api') ? url.path.substring(4) : url.path;
  Map<String, dynamic> get json =>
      body.isEmpty ? <String, dynamic>{} : jsonDecode(body) as Map<String, dynamic>;
  String? header(String name) => headers[name.toLowerCase()];
  @override
  String toString() => '$method $path${url.hasQuery ? '?${url.query}' : ''}';
}

typedef ApiHandler = FutureOr<http.Response> Function(RecordedRequest req);

http.Response jsonResponse(int status, [Object? json, Map<String, String> headers = const {}]) {
  return http.Response(
    json == null ? '' : jsonEncode(json),
    status,
    headers: {'content-type': 'application/json; charset=utf-8', ...headers},
  );
}

class FakeApi {
  final Map<String, ApiHandler> _routes = {};
  final List<RecordedRequest> requests = [];
  final List<String> unhandled = [];

  void on(String method, String path, ApiHandler handler) => _routes['$method $path'] = handler;

  void reply(String method, String path, int status,
      [Object? json, Map<String, String> headers = const {}]) {
    on(method, path, (_) => jsonResponse(status, json, headers));
  }

  /// Answers call #1 with handlers[0], call #2 with handlers[1], ... (last repeats).
  void replySequence(String method, String path, List<ApiHandler> handlers) {
    var i = 0;
    on(method, path, (r) => handlers[i < handlers.length ? i++ : handlers.length - 1](r));
  }

  void networkDown(String method, String path) =>
      on(method, path, (_) => throw http.ClientException('offline'));

  List<RecordedRequest> calls(String method, String path) =>
      requests.where((r) => r.method == method && r.path == path).toList();

  Future<http.Response> handle(http.Request request) async {
    final rec = RecordedRequest(
      request.method,
      request.url,
      request.headers.map((k, v) => MapEntry(k.toLowerCase(), v)),
      request.body,
    );
    requests.add(rec);
    final handler = _routes['${rec.method} ${rec.path}'];
    if (handler == null) {
      unhandled.add(rec.toString());
      return jsonResponse(404, {'code': 'not_found', 'message': 'not mocked'});
    }
    return handler(rec);
  }
}

/// Run [body] with every `package:http` call routed to [api].
Future<T> withApi<T>(FakeApi api, Future<T> Function() body) =>
    http.runWithClient(body, () => MockClient(api.handle));

/// Tracks the navigator stack so tests can assert where the user ended up.
class RouteLog extends NavigatorObserver {
  final List<Route<dynamic>> _routes = [];

  List<String?> get stack => _routes.map((r) => r.settings.name).toList();

  /// Top-most NAMED route (dialogs and sheets are unnamed and ignored).
  String? get top {
    for (final r in _routes.reversed) {
      if (r.settings.name != null) return r.settings.name;
    }
    return null;
  }

  /// Arguments of the top-most NAMED route (what a screen passed to the next one).
  Object? get topArguments {
    for (final r in _routes.reversed) {
      if (r.settings.name != null) return r.settings.arguments;
    }
    return null;
  }

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) => _routes.add(route);
  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) => _routes.remove(route);
  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) => _routes.remove(route);
  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) {
    final i = oldRoute == null ? -1 : _routes.indexOf(oldRoute);
    if (newRoute == null) return;
    if (i >= 0) {
      _routes[i] = newRoute;
    } else {
      _routes.add(newRoute);
    }
  }
}

Route<dynamic> _stub(RouteSettings s) => MaterialPageRoute<void>(
      settings: s,
      builder: (_) => Scaffold(body: Center(child: Text('stub ${s.name}'))),
    );

/// Mounts [screen] on top of a stub '/base' route. Every other named route is a stub.
/// Call this INSIDE [withApi].
Future<RouteLog> launch(
  WidgetTester tester,
  Widget screen, {
  Object? arguments,
  String? token,
  Size size = const Size(1080, 2600),
}) async {
  FlutterSecureStorage.setMockInitialValues({if (token != null) tokenKey: token});
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  final log = RouteLog();
  await tester.pumpWidget(MaterialApp(
    // A fresh key forces a brand-new Navigator every time. Without it, calling
    // launch() twice in one test reuses the old navigator (and its old route).
    key: UniqueKey(),
    navigatorObservers: [log],
    initialRoute: '/under_test',
    onGenerateInitialRoutes: (_) => [
      _stub(const RouteSettings(name: '/base')),
      MaterialPageRoute<void>(
        settings: RouteSettings(name: '/under_test', arguments: arguments),
        builder: (_) => screen,
      ),
    ],
    onGenerateRoute: _stub,
  ));
  return log;
}

/// pumpAndSettle hangs on endless spinners/shimmers, so pump a fixed number of frames.
Future<void> pumpFrames(WidgetTester tester,
    {int frames = 6, Duration step = const Duration(milliseconds: 100)}) async {
  for (var i = 0; i < frames; i++) {
    await tester.pump(step);
  }
}

Future<void> enterField(WidgetTester tester, int index, String text) async {
  final field = find.byType(TextFormField).at(index);
  await tester.ensureVisible(field);
  await tester.enterText(field, text);
  await tester.pump();
}

Future<void> tapText(WidgetTester tester, String text) async {
  final target = find.text(text).first;
  await tester.ensureVisible(target);
  await tester.pump();
  await tester.tap(target, warnIfMissed: false);
  await tester.pump();
}

Future<String?> storedToken() => const FlutterSecureStorage().read(key: tokenKey);

/// Fails the test if the widget tree threw (type errors, null errors, overflow is NOT included).
void expectNoException(WidgetTester tester) {
  final e = tester.takeException();
  expect(e, isNull, reason: 'a screen threw while building/handling the response: $e');
}

/// Contract §1: every call sends Accept + Accept-Language; Bearer on all but login/register.
void expectContractHeaders(FakeApi api) {
  for (final r in api.requests) {
    expect(r.header('accept'), 'application/json', reason: '$r must send Accept: application/json');
    expect(['ar', 'en'], contains(r.header('accept-language')),
        reason: '$r must send Accept-Language ar|en');
    if (r.path != '/login' && r.path != '/register') {
      expect(r.header('authorization'), startsWith('Bearer '),
          reason: '$r must send the Bearer token');
    }
  }
}

/// Contract §10: a validation message belongs UNDER its field, not in a banner.
void expectErrorUnderField(int fieldIndex, String message) {
  expect(
    find.descendant(
        of: find.byType(TextFormField).at(fieldIndex), matching: find.text(message)),
    findsOneWidget,
    reason: '"$message" should be shown as the error text of field #$fieldIndex',
  );
}

/// Contract §10: 401 (outside login) => token cleared AND user sent to /login.
Future<void> expectLoggedOut(RouteLog log) async {
  expect(await storedToken(), isNull, reason: 'a 401 must clear the stored token');
  expect(log.top, '/login', reason: 'a 401 must route to the login screen');
}
