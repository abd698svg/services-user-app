// New request is step 1 of the flow (docs/request-flow.md): it collects the form,
// uploads the image, and hands the DRAFT to /ai_analysis. It never posts /requests;
// those tests live in confirm_submission_test.dart.
// Field order assumed: 0 = title, 1 = description, 2 = location.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fixtures.dart';
import 'harness.dart';
import 'screens.dart';

FakeApi baseApi() => FakeApi()..reply('GET', '/departments', 200, departmentsJson());

Future<void> openForm(
  WidgetTester tester,
  FakeApi api,
  Future<void> Function(RouteLog log) body, {
  bool pickDepartment = true,
}) =>
    withApi(api, () async {
      final log = await launch(tester, const NewRequestScreen(), token: 'tok');
      await tester.pump(const Duration(milliseconds: 500)); // departments
      await pumpFrames(tester);
      await enterField(tester, 0, 'Wi-Fi is down');
      await enterField(tester, 1, 'No connection in the library since this morning.');
      if (pickDepartment) await tapText(tester, 'الدعم التقني');
      await body(log);
    });

Future<void> continueToAnalysis(WidgetTester tester) async {
  await tapText(tester, 'متابعة');
  await pumpFrames(tester);
}

Map<String, dynamic> draftOf(RouteLog log) =>
    Map<String, dynamic>.from(log.topArguments as Map);

void main() {
  testWidgets('متابعة opens /ai_analysis with the draft; nothing is posted', (tester) async {
    final api = baseApi();
    await openForm(tester, api, (log) async {
      await continueToAnalysis(tester);
      expect(log.top, '/ai_analysis');
      final draft = draftOf(log);
      expect(draft['title'], 'Wi-Fi is down');
      expect(draft['description'], 'No connection in the library since this morning.');
      expect(draft['location'], isNull, reason: 'empty location is null');
      expect(draft['department_id'], 1);
      expect(draft['department_name'], 'الدعم التقني');
      expect(draft['attachment_id'], isNull);
      expect(api.calls('POST', '/requests'), isEmpty,
          reason: 'only Confirm submission posts /requests');
      expect(api.calls('POST', '/requests/analyze'), isEmpty,
          reason: 'AI analysis calls analyze, not New request');
      expectContractHeaders(api);
    });
  });

  testWidgets('the department is optional (automatic triage)', (tester) async {
    await openForm(tester, baseApi(), pickDepartment: false, (log) async {
      await continueToAnalysis(tester);
      expect(log.top, '/ai_analysis');
      expect(draftOf(log)['department_id'], isNull);
    });
  });

  testWidgets('tapping the selected department again clears it', (tester) async {
    await openForm(tester, baseApi(), (log) async {
      await tapText(tester, 'الدعم التقني'); // second tap = deselect
      await continueToAnalysis(tester);
      expect(draftOf(log)['department_id'], isNull);
    });
  });

  testWidgets('empty title/description: stays on the form', (tester) async {
    final api = baseApi();
    await withApi(api, () async {
      final log = await launch(tester, const NewRequestScreen(), token: 'tok');
      await pumpFrames(tester);
      await continueToAnalysis(tester);
      expect(log.top, '/under_test');
    });
  });

  testWidgets('422 errors relayed back from the flow appear UNDER their fields (§10)',
      (tester) async {
    const msg = 'الوصف قصير جداً.';
    await openForm(tester, baseApi(), (log) async {
      await continueToAnalysis(tester);
      expect(log.top, '/ai_analysis');

      // AI analysis (or Confirm via AI analysis) pops the server's field errors.
      tester.state<NavigatorState>(find.byType(Navigator).first).pop({
        'field_errors': {'description': msg},
      });
      await pumpFrames(tester);

      expect(log.top, '/under_test');
      expectErrorUnderField(1, msg);
    });
  });

  testWidgets('editing a field clears its relayed error', (tester) async {
    const msg = 'عنوان الطلب قصير جداً.';
    await openForm(tester, baseApi(), (log) async {
      await continueToAnalysis(tester);
      tester.state<NavigatorState>(find.byType(Navigator).first).pop({
        'field_errors': {'title': msg},
      });
      await pumpFrames(tester);
      expectErrorUnderField(0, msg);

      await enterField(tester, 0, 'Wi-Fi is down in building B');
      expect(find.text(msg), findsNothing);
    });
  });
}
