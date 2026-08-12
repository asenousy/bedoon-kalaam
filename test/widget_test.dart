// Basic smoke test for the Bedoon Kalaam app.

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/material.dart';

import 'package:bedoon_kalaam/main.dart';

void main() {
  testWidgets('Home screen shows placeholder and suggestion button', (tester) async {
    await tester.pumpWidget(const BedoonKalaamApp());
    await tester.pump();

    expect(find.text('اضغط على الزر للحصول على اقتراح'), findsOneWidget);
    expect(find.text('اقتراح آخر'), findsOneWidget);
  });

  testWidgets('Settings offers ad removal and purchase restoration', (
    tester,
  ) async {
    await tester.pumpWidget(const BedoonKalaamApp());
    await tester.pump();

    await tester.tap(find.byIcon(Icons.settings_outlined));
    await tester.pump();

    expect(find.text('تطبيق بدون إعلانات'), findsOneWidget);
    expect(find.text('استعادة شراء سابق'), findsOneWidget);
  });
}
