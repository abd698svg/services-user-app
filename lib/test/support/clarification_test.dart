// Covers the Map-vs-String crash. DELETE this file if you delete clarification_screen.dart
// (then static_contract_test.dart keeps you honest about leftovers).
import 'package:flutter_test/flutter_test.dart';

import 'support/fixtures.dart';
import 'support/harness.dart';
import 'support/screens.dart';

void main() {
  testWidgets('departments render with the Arabic name and can be selected', (tester) async {
    final api = FakeApi()..reply('GET', '/departments', 200, departmentsJson());
    await withApi(api, () async {
      await launch(tester, const ClarificationScreen(), token: 'tok');
      await pumpFrames(tester);

      // Step 1: pick a clarification option, continue to the department list.
      await tapText(tester, 'أخرى');
      await tapText(tester, 'متابعة');
      await pumpFrames(tester, frames: 8);

      expectNoException(tester);
      expect(find.text('الدعم التقني'), findsOneWidget);
      expect(find.text('الصيانة'), findsOneWidget); // description is null => must not crash

      await tapText(tester, 'الصيانة');
      await pumpFrames(tester);
      expectNoException(tester); // selection used to compare String? with a Map
    });
  });
}
