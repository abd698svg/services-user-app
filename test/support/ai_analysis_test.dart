// AI analysis (contract v1.4 §5, docs/request-flow.md §3–§4): one test per row of
// the response → state table, plus solved and the analyze error paths.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'core.dart';
import 'fixtures.dart';
import 'harness.dart';
import 'screens.dart';

const leak = 'SERVER_MESSAGE_MUST_NOT_BE_SHOWN';

Future<void> openAnalysis(
  WidgetTester tester,
  FakeApi api,
  Future<void> Function(RouteLog log) body, {
  Object? draft,
}) => withApi(api, () async {
  api.reply('GET', '/departments', 200, departmentsJson());
  final log = await launch(
    tester,
    const AiAnalysisScreen(),
    arguments: draft ?? requestDraft(attachmentId: 'up-1'),
    token: 'tok',
  );
  await pumpFrames(tester);
  await body(log);
});

Map<String, dynamic> argsOf(RouteLog log) =>
    Map<String, dynamic>.from(log.topArguments as Map);

void main() {
  group('POST /requests/analyze', () {
    testWidgets(
      'automatic mode: title + description, no department_id, no null location',
      (tester) async {
        final api = FakeApi()
          ..reply('POST', '/requests/analyze', 200, analysisJson());
        await openAnalysis(tester, api, (_) async {
          final call = api.calls('POST', '/requests/analyze').single;
          expect(call.json['title'], 'Wi-Fi is down');
          expect(
            call.json['description'],
            'No connection in the library since this morning.',
          );
          expect(call.json.containsKey('department_id'), isFalse);
          expect(call.json.containsKey('location'), isFalse);
          expectContractHeaders(api);
        });
      },
    );

    testWidgets('opened without a draft: explains and calls nothing', (
      tester,
    ) async {
      final api = FakeApi();
      await openAnalysis(tester, api, draft: 'not a map', (_) async {
        expectNoException(tester);
        expect(find.textContaining('لا توجد بيانات طلب'), findsOneWidget);
        expect(api.requests, isEmpty);
      });
    });
  });

  group('response → state (request-flow.md §3)', () {
    testWidgets('row 3 answered: steps, every source, and "تم حل مشكلتي"', (
      tester,
    ) async {
      final api = FakeApi()
        ..reply(
          'POST',
          '/requests/analyze',
          200,
          analysisJson(
            sources: const [
              {'article_id': 25, 'title': 'Connecting to campus Wi-Fi'},
              {'article_id': 26, 'title': 'Eduroam setup'},
            ],
          ),
        );
      await openAnalysis(tester, api, (_) async {
        expectNoException(tester);
        expect(
          find.text('Restart the device and reconnect to the campus network.'),
          findsOneWidget,
        );
        expect(find.text('المصدر: Connecting to campus Wi-Fi'), findsOneWidget);
        expect(find.text('المصدر: Eduroam setup'), findsOneWidget);
        expect(find.text('تم حل مشكلتي'), findsOneWidget);
        expect(
          find.text('الدعم التقني'),
          findsOneWidget,
          reason: 'suggested department',
        );
      });
    });

    testWidgets('long AI response and source title do not overflow', (
      tester,
    ) async {
      final longSourceTitle = List.filled(
        30,
        'Campus network troubleshooting',
      ).join(' ');
      final longStep = List.filled(
        60,
        'Restart the device and reconnect',
      ).join(' ');
      final api = FakeApi()
        ..reply(
          'POST',
          '/requests/analyze',
          200,
          analysisJson(
            steps: [longStep],
            sources: [
              {'article_id': 25, 'title': longSourceTitle},
            ],
          ),
        );

      await openAnalysis(tester, api, (_) async {
        expectNoException(tester);
        expect(find.text(longStep), findsOneWidget);
      });
    });

    testWidgets(
      'row 3 → "أحتاج إلى مساعدة إضافية" opens Confirm with the payload',
      (tester) async {
        final api = FakeApi()
          ..reply('POST', '/requests/analyze', 200, analysisJson());
        await openAnalysis(tester, api, (log) async {
          await tapText(tester, 'أحتاج إلى مساعدة إضافية');
          await pumpFrames(tester);
          expect(log.top, '/confirm_submission');
          final payload = argsOf(log);
          expect(payload['analysis_id'], 101);
          expect(payload['department_id'], 1);
          expect(payload['department_name'], 'الدعم التقني');
          expect(payload['attachment_id'], 'up-1');
          expect(payload['title'], 'Wi-Fi is down');
        });
      },
    );

    testWidgets('row 4 no_answer: no solution, no "solved", can still submit', (
      tester,
    ) async {
      final api = FakeApi()
        ..reply(
          'POST',
          '/requests/analyze',
          200,
          analysisJson(id: 102, solutionStatus: 'no_answer'),
        );
      await openAnalysis(tester, api, (_) async {
        expect(
          find.text('لم نجد إرشادات مناسبة في قاعدة المعرفة'),
          findsOneWidget,
        );
        expect(find.text('تم حل مشكلتي'), findsNothing);
        expect(find.text('أحتاج إلى مساعدة إضافية'), findsOneWidget);
      });
    });

    testWidgets(
      'row 1 safety: safety card, no steps, submits to the suggested department',
      (tester) async {
        final api = FakeApi()
          ..reply('POST', '/requests/analyze', 200, analysisSafety());
        await openAnalysis(tester, api, (log) async {
          expect(find.text('قد يكون هناك خطر على السلامة'), findsOneWidget);
          expect(find.text('الحل المقترح'), findsNothing);
          expect(find.text('تم حل مشكلتي'), findsNothing);

          await tapText(tester, 'إرسال الطلب للقسم');
          await pumpFrames(tester);
          expect(log.top, '/confirm_submission');
          expect(argsOf(log)['department_id'], 2);
          expect(argsOf(log)['analysis_id'], 103);
        });
      },
    );

    testWidgets(
      'row 1 wins over "unavailable": AI failure example shows the safety state',
      (tester) async {
        final api = FakeApi()
          ..reply('POST', '/requests/analyze', 200, analysisAiFailure());
        await openAnalysis(tester, api, (log) async {
          expect(find.text('قد يكون هناك خطر على السلامة'), findsOneWidget);
          // No suggested department: select one on this screen first.
          await tapText(tester, 'الصيانة');
          await tapText(tester, 'إرسال الطلب للقسم');
          await pumpFrames(tester);
          expect(log.top, '/confirm_submission');
          expect(argsOf(log)['department_id'], 2);
          expect(argsOf(log)['analysis_id'], 104);
        });
      },
    );

    testWidgets(
      'row 2 needs_manual_department: choose a department, then Confirm with analysis_id',
      (tester) async {
        final api = FakeApi()
          ..reply('POST', '/requests/analyze', 200, analysisNeedsManual());
        await openAnalysis(tester, api, (log) async {
          expect(find.text('أحتاج إلى مساعدة إضافية'), findsNothing);
          await tapText(tester, 'شؤون الطلاب');
          await tapText(tester, 'متابعة');
          await pumpFrames(tester);
          expect(log.top, '/confirm_submission');
          expect(argsOf(log)['department_id'], 3);
          expect(argsOf(log)['department_name'], 'شؤون الطلاب');
          expect(argsOf(log)['analysis_id'], 105);
        });
      },
    );

    testWidgets('unknown enum values never crash or show raw codes (§6)', (
      tester,
    ) async {
      final api = FakeApi()
        ..reply(
          'POST',
          '/requests/analyze',
          200,
          analysisJson(type: 'complaint', priority: 'urgent', category: null),
        );
      await openAnalysis(tester, api, (_) async {
        expectNoException(tester);
        expect(find.text('complaint'), findsNothing);
        expect(find.text('urgent'), findsNothing);
        expect(find.text('غير مصنف'), findsWidgets);
      });
    });
  });

  group('POST /analyses/{id}/solved', () {
    Future<void> solved(
      WidgetTester tester,
      int status,
      Object? json,
      Future<void> Function(RouteLog log, FakeApi api) body,
    ) async {
      final api = FakeApi()
        ..reply('POST', '/requests/analyze', 200, analysisJson())
        ..reply('POST', '/analyses/101/solved', status, json);
      await openAnalysis(tester, api, (log) async {
        await tapText(tester, 'تم حل مشكلتي');
        await pumpFrames(tester);
        await body(log, api);
      });
    }

    testWidgets('204: no body is sent, the student goes home', (tester) async {
      await solved(tester, 204, null, (log, api) async {
        final call = api.calls('POST', '/analyses/101/solved').single;
        expect(call.body, isEmpty);
        expect(log.top, '/home');
      });
    });

    testWidgets(
      '409 analysis_already_submitted: goes to My requests, never resubmits',
      (tester) async {
        await solved(
          tester,
          409,
          errorJson('analysis_already_submitted', leak),
          (log, api) async {
            expect(log.top, '/my_requests');
            expect(api.calls('POST', '/requests'), isEmpty);
          },
        );
      },
    );

    testWidgets('422 analysis_not_answered: local text, stays', (tester) async {
      await solved(tester, 422, errorJson('analysis_not_answered', leak), (
        log,
        _,
      ) async {
        expect(
          find.text(messageForCode('analysis_not_answered')),
          findsOneWidget,
        );
        expect(find.textContaining(leak), findsNothing);
        expect(log.top, '/under_test');
      });
    });

    testWidgets('404: local text and "solved" disappears', (tester) async {
      await solved(tester, 404, errorJson('not_found', leak), (log, _) async {
        expect(find.text(messageForCode('not_found')), findsOneWidget);
        expect(find.text('تم حل مشكلتي'), findsNothing);
        expect(log.top, '/under_test');
      });
    });
  });

  group('analyze errors (request-flow.md §4)', () {
    testWidgets('422 field errors pop back to New request', (tester) async {
      final api = FakeApi()
        ..reply(
          'POST',
          '/requests/analyze',
          422,
          errorJson('validation_failed', 'Invalid.', {
            'description': ['Too short.'],
          }),
        );
      await openAnalysis(tester, api, (log) async {
        expect(log.top, '/base');
      });
    });

    testWidgets(
      '429: countdown, retry blocked, department choice still possible',
      (tester) async {
        final api = FakeApi()
          ..reply(
            'POST',
            '/requests/analyze',
            429,
            errorJson('too_many_requests', leak),
            {'retry-after': '42'},
          );
        await openAnalysis(tester, api, (log) async {
          expect(find.textContaining('42'), findsWidgets);
          expect(find.textContaining(leak), findsNothing);
          await tapText(tester, 'إعادة المحاولة');
          await pumpFrames(tester);
          expect(api.calls('POST', '/requests/analyze'), hasLength(1));
          await tapText(tester, 'الدعم التقني');
          await tapText(tester, 'متابعة');
          expect(log.top, '/confirm_submission');
          expect(argsOf(log)['department_id'], 1);
          expect(argsOf(log)['analysis_id'], isNull);
        });
      },
    );

    testWidgets(
      '500: error state, session kept, department path submits WITHOUT analysis_id',
      (tester) async {
        final api = FakeApi()
          ..reply(
            'POST',
            '/requests/analyze',
            500,
            errorJson('server_error', leak),
          );
        await openAnalysis(tester, api, (log) async {
          expectNoException(tester);
          expect(find.textContaining(leak), findsNothing);
          expect(await storedToken(), 'tok');

          await tapText(tester, 'الدعم التقني');
          await tapText(tester, 'متابعة');
          await pumpFrames(tester);
          expect(log.top, '/confirm_submission');
          expect(argsOf(log)['department_id'], 1);
          expect(argsOf(log)['analysis_id'], isNull);
        });
      },
    );

    testWidgets('offline: error state, session kept', (tester) async {
      final api = FakeApi()..networkDown('POST', '/requests/analyze');
      await openAnalysis(tester, api, (log) async {
        expectNoException(tester);
        expect(await storedToken(), 'tok');
        expect(log.top, '/under_test');
      });
    });

    testWidgets('401 clears the token and routes to /login', (tester) async {
      final api = FakeApi()
        ..reply(
          'POST',
          '/requests/analyze',
          401,
          errorJson('unauthenticated', 'x'),
        );
      await openAnalysis(tester, api, (log) async => expectLoggedOut(log));
    });
  });
}
