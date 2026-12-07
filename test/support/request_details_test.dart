// Covers: attachment crash, category object, priority/type mapping, timeline
// fields, 401 handling, and "only 401 logs you out".
import 'package:flutter_test/flutter_test.dart';

import 'fixtures.dart';
import 'harness.dart';
import 'screens.dart';

/// Opens the details screen for request 123 inside the fake-API zone.
Future<void> openDetails(
  WidgetTester tester,
  FakeApi api,
  Future<void> Function(RouteLog log) body,
) =>
    withApi(api, () async {
      final log = await launch(tester, const RequestDetailsScreen(), arguments: '123', token: 'tok');
      await pumpFrames(tester);
      await body(log);
    });

void main() {
  testWidgets('renders the full contract payload without throwing', (tester) async {
    final api = FakeApi()..reply('GET', '/requests/123', 200, requestDetail());
    await openDetails(tester, api, (_) async {
      expectNoException(tester);
      expectContractHeaders(api);
      // A Map/JSON blob must never leak into the UI.
      expect(find.textContaining('{'), findsNothing);
      expect(find.textContaining('mime'), findsNothing);
      expect(find.textContaining('key:'), findsNothing);
      expect(find.text('Wi-Fi is down in building B'), findsWidgets);
    });
  });

  testWidgets('category {key,name} shows the localized Arabic name', (tester) async {
    final api = FakeApi()..reply('GET', '/requests/123', 200, requestDetail());
    await openDetails(tester, api, (_) async {
      expectNoException(tester);
      expect(find.text('الشبكات'), findsWidgets);
    });
  });

  // Contract §6: priority codes are lowercase. Labels come from the existing chip.
  const priorityLabels = {
    'high': 'أولوية عالية',
    'medium': 'أولوية متوسطة',
    'low': 'أولوية منخفضة',
  };
  for (final e in priorityLabels.entries) {
    testWidgets('priority "${e.key}" maps to "${e.value}"', (tester) async {
      final api = FakeApi()..reply('GET', '/requests/123', 200, requestDetail(priority: e.key));
      await openDetails(tester, api, (_) async {
        expectNoException(tester);
        expect(find.text(e.value), findsOneWidget);
      });
    });
  }

  testWidgets('raw type codes are mapped to labels, never shown as-is', (tester) async {
    for (final code in ['issue', 'service_request', 'inquiry']) {
      final api = FakeApi()..reply('GET', '/requests/123', 200, requestDetail(type: code));
      await openDetails(tester, api, (_) async {
        expectNoException(tester);
        expect(find.text(code), findsNothing, reason: 'type "$code" must be shown as a label');
      });
    }
  });

  testWidgets('null type/category/priority/suggestion/attachment => "not classified"', (tester) async {
    final api = FakeApi()
      ..reply(
        'GET',
        '/requests/123',
        200,
        requestDetail(
            type: null, category: null, priority: null, suggestedDepartment: null, attachment: null),
      );
    await openDetails(tester, api, (_) async {
      expectNoException(tester);
      expect(find.text('غير مصنف'), findsWidgets);
    });
  });

  testWidgets('unknown enum values never crash (§6)', (tester) async {
    final api = FakeApi()
      ..reply(
        'GET',
        '/requests/123',
        200,
        requestDetail(
          status: 'archived',
          type: 'future_type',
          priority: 'urgent',
          category: const {
            'key': 'zzz',
            'name': {'ar': 'فئة جديدة', 'en': 'New category'}
          },
        ),
      );
    await openDetails(tester, api, (_) async => expectNoException(tester));
  });

  testWidgets('timeline uses contract fields (message, departments) and ignores unknown events',
      (tester) async {
    final api = FakeApi()..reply('GET', '/requests/123', 200, requestDetail());
    await openDetails(tester, api, (_) async {
      expectNoException(tester);
      expect(find.textContaining('Your request is being reviewed.'), findsOneWidget);
      // redirected event names the department it came from
      expect(find.textContaining('الدعم التقني'), findsWidgets);
    });
  });

  testWidgets('a 401 clears the token and routes to /login (§10)', (tester) async {
    final api = FakeApi()
      ..reply('GET', '/requests/123', 401, errorJson('unauthenticated', 'Unauthenticated.'));
    await openDetails(tester, api, (log) async => expectLoggedOut(log));
  });

  testWidgets('404 shows the error state and keeps the session', (tester) async {
    final api = FakeApi()
      ..reply('GET', '/requests/123', 404, errorJson('not_found', 'Not found.'));
    await openDetails(tester, api, (log) async {
      expect(find.text('تعذر تحميل تفاصيل الطلب'), findsOneWidget);
      expect(await storedToken(), 'tok');
      expect(log.top, '/under_test');
    });
  });

  testWidgets('500 keeps the session', (tester) async {
    final api = FakeApi()..reply('GET', '/requests/123', 500, errorJson('server_error', 'Oops'));
    await openDetails(tester, api, (log) async {
      expect(await storedToken(), 'tok');
      expect(log.top, '/under_test');
    });
  });

  testWidgets('network failure keeps the session', (tester) async {
    final api = FakeApi()..networkDown('GET', '/requests/123');
    await openDetails(tester, api, (log) async {
      expect(await storedToken(), 'tok');
      expect(log.top, '/under_test');
    });
  });
}
