import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:university_services/core/widgets/error_state_card.dart';

void main() {
  testWidgets('error card fits a 360px RTL viewport', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(360, 800);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      const MaterialApp(
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: Scaffold(
            body: Center(
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: 20),
                child: ErrorStateCard(
                  title: 'تعذر تحميل تفاصيل الطلب',
                  message: 'ليس لديك صلاحية للوصول إلى هذا الطلب أو حدث خطأ في الاتصال.',
                  onRetry: _retry,
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.getSize(find.byType(ErrorStateCard)).width, 320);
    expect(tester.takeException(), isNull);
  });
}

void _retry() {}
