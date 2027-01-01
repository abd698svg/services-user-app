// Clarification = manual department picker (docs/request-flow.md decision 7).
// Covers the Map-vs-String crash and the result it pops to AI analysis.
import 'package:flutter/material.dart' show Size;
import 'package:flutter_test/flutter_test.dart';

import 'fixtures.dart';
import 'harness.dart';
import 'screens.dart';

void main() {
  testWidgets('departments render with the Arabic name and can be selected', (
    tester,
  ) async {
    final api = FakeApi()..reply('GET', '/departments', 200, departmentsJson());
    await withApi(api, () async {
      await launch(tester, const ClarificationScreen(), token: 'tok');
      await pumpFrames(tester);

      expectNoException(tester);
      expect(find.text('الدعم التقني'), findsOneWidget);
      expect(
        find.text('الصيانة'),
        findsOneWidget,
      ); // description is null => must not crash

      await tapText(tester, 'الصيانة');
      await pumpFrames(tester);
      expectNoException(tester); // selection used to compare String? with a Map
    });
  });

  testWidgets('متابعة pops the chosen department for AI analysis', (
    tester,
  ) async {
    final api = FakeApi()..reply('GET', '/departments', 200, departmentsJson());
    await withApi(api, () async {
      final log = await launch(
        tester,
        const ClarificationScreen(),
        token: 'tok',
      );
      await pumpFrames(tester);
      await tapText(tester, 'الصيانة');
      await tapText(tester, 'متابعة');
      await pumpFrames(tester);
      expectNoException(tester);
      expect(log.top, '/base', reason: 'popped back to the caller');
    });
  });

  testWidgets('long department name and description do not overflow', (
    tester,
  ) async {
    final longName = List.filled(80, 'Student affairs department').join(' ');
    final longDescription = List.filled(
      120,
      'Academic records and student services',
    ).join(' ');
    final api = FakeApi()
      ..reply('GET', '/departments', 200, {
        'data': [
          {
            'id': 7,
            'slug': 'student_affairs',
            'name': {'ar': longName, 'en': longName},
            'description': {'ar': longDescription, 'en': longDescription},
          },
        ],
      });

    await withApi(api, () async {
      await launch(
        tester,
        const ClarificationScreen(),
        token: 'tok',
        size: const Size(360, 640),
      );
      await pumpFrames(tester);
      expectNoException(tester);
      expect(find.textContaining('Student affairs department'), findsOneWidget);
    });
  });
}
