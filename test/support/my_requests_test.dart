// Covers: server-side `group`, pagination, unknown status, UTC->local dates, 401.
//
// TIP: the date test only proves something when the machine is NOT in UTC.
//   TZ=Asia/Damascus flutter test test/my_requests_test.dart
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fixtures.dart';
import 'harness.dart';
import 'screens.dart';

Future<void> openList(
  WidgetTester tester,
  FakeApi api,
  Future<void> Function(RouteLog log) body, {
  Size size = const Size(1080, 2600),
}) =>
    withApi(api, () async {
      final log = await launch(tester, const MyRequestsScreen(), token: 'tok', size: size);
      await pumpFrames(tester);
      await body(log);
    });

void main() {
  testWidgets('sends contract headers and renders items', (tester) async {
    final api = FakeApi()
      ..reply('GET', '/requests', 200, listPage([listItem(1, 'طلب أول', status: 'in_progress')]));
    await openList(tester, api, (_) async {
      expectNoException(tester);
      expectContractHeaders(api);
      expect(find.text('طلب أول'), findsOneWidget);
    });
  });

  testWidgets('Active / Completed tabs ask the SERVER via ?group= (§5)', (tester) async {
    final api = FakeApi()..reply('GET', '/requests', 200, listPage([listItem(1, 'طلب أول')]));
    await openList(tester, api, (_) async {
      await tapText(tester, 'نشط');
      await pumpFrames(tester);
      expect(api.requests.any((r) => r.path == '/requests' && r.url.queryParameters['group'] == 'active'),
          isTrue,
          reason: 'expected GET /requests?group=active, saw ${api.requests}');

      await tapText(tester, 'مكتمل');
      await pumpFrames(tester);
      expect(
          api.requests.any((r) => r.path == '/requests' && r.url.queryParameters['group'] == 'completed'),
          isTrue,
          reason: 'expected GET /requests?group=completed, saw ${api.requests}');
    });
  });

  testWidgets('loads the next page while current_page < last_page (§5)', (tester) async {
    final api = FakeApi()
      ..on('GET', '/requests', (r) {
        if (r.url.queryParameters['page'] == '2') {
          return jsonResponse(
              200, listPage([listItem(900, 'طلب الصفحة الثانية')], page: 2, lastPage: 2));
        }
        return jsonResponse(
          200,
          listPage([for (var i = 1; i <= 15; i++) listItem(i, 'طلب رقم $i')], page: 1, lastPage: 2),
        );
      });
    // Short viewport so the 15 cards actually scroll.
    await openList(tester, api, size: const Size(800, 900), (_) async {
      await tester.drag(find.byType(Scrollable).first, const Offset(0, -6000));
      await pumpFrames(tester);
      expect(api.requests.any((r) => r.url.queryParameters['page'] == '2'), isTrue,
          reason: 'scrolling to the end must request page 2; saw ${api.requests}');
      await tester.drag(find.byType(Scrollable).first, const Offset(0, -6000));
      await pumpFrames(tester);
      expect(find.text('طلب الصفحة الثانية'), findsOneWidget);
    });
  });

  testWidgets('does not request page 2 when last_page is 1', (tester) async {
    final api = FakeApi()
      ..reply('GET', '/requests', 200,
          listPage([for (var i = 1; i <= 15; i++) listItem(i, 'طلب رقم $i')], page: 1, lastPage: 1));
    await openList(tester, api, size: const Size(800, 900), (_) async {
      await tester.drag(find.byType(Scrollable).first, const Offset(0, -6000));
      await pumpFrames(tester);
      expect(api.requests.any((r) => r.url.queryParameters['page'] == '2'), isFalse);
    });
  });

  testWidgets('an unknown status is NOT shown as "New" (§6)', (tester) async {
    final api = FakeApi()
      ..reply('GET', '/requests', 200, listPage([listItem(1, 'طلب غريب', status: 'archived')]));
    await openList(tester, api, (_) async {
      expectNoException(tester);
      expect(find.text('طلب غريب'), findsOneWidget);
      // Adjust if you localise the badge labels.
      expect(find.text('New'), findsNothing);
    });
  });

  testWidgets('created_at is converted from UTC to local time (§1)', (tester) async {
    const iso = '2026-11-09T23:30:00.000000Z';
    final api = FakeApi()
      ..reply('GET', '/requests', 200, listPage([listItem(1, 'طلب', createdAt: iso)]));
    await openList(tester, api, (_) async {
      final local = DateTime.parse(iso).toLocal();
      // Adjust the format below if you change how the date is displayed.
      expect(find.text('${local.day}/${local.month}/${local.year}'), findsOneWidget);
    });
  });

  testWidgets('a 401 clears the token and routes to /login (§10)', (tester) async {
    final api = FakeApi()
      ..reply('GET', '/requests', 401, errorJson('unauthenticated', 'Unauthenticated.'));
    await openList(tester, api, (log) async => expectLoggedOut(log));
  });

  testWidgets('a 500 shows the retry state and keeps the session', (tester) async {
    final api = FakeApi()..reply('GET', '/requests', 500, errorJson('server_error', 'Oops'));
    await openList(tester, api, (log) async {
      expect(find.text('إعادة المحاولة'), findsOneWidget);
      expect(await storedToken(), 'tok');
      expect(log.top, '/under_test');
    });
  });
}
