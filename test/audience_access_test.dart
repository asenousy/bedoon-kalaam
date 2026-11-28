import 'package:bedoon_kalaam/main.dart';
import 'package:bedoon_kalaam/models/item.dart';
import 'package:bedoon_kalaam/screens/home_screen.dart';
import 'package:bedoon_kalaam/services/legacy_age_flag.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('game opens directly without an age prompt or catalog switch', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({LegacyAgeFlag.profileKey: true});
    await tester.pumpWidget(const BedoonKalaamApp());
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('ready-button')), findsOneWidget);
    expect(find.byKey(const ValueKey('birth-month')), findsNothing);
    expect(find.byKey(const ValueKey('birth-year')), findsNothing);
    expect(
      (await SharedPreferences.getInstance()).containsKey(
        LegacyAgeFlag.profileKey,
      ),
      isFalse,
    );

    await tester.tap(find.byIcon(Icons.settings_outlined));
    await tester.pump();
    expect(find.byType(SwitchListTile), findsNothing);
    expect(find.text('تطبيق بدون إعلانات'), findsOneWidget);
    expect(find.text('استعادة شراء سابق'), findsOneWidget);
    expect(find.text('سياسة الخصوصية'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('report-inappropriate-ad')),
      findsOneWidget,
    );
    expect(find.text('الإبلاغ عن إعلان غير مناسب'), findsOneWidget);
  });

  testWidgets('game draws a bundled title without an age decision', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(
      const MaterialApp(
        home: HomeScreen(initialItems: [Item('بكار', ItemCategory.series)]),
      ),
    );
    await tester.pump();

    await tester.tap(find.byKey(const ValueKey('ready-button')));
    await tester.pump();
    expect(find.text('بكار'), findsOneWidget);
    expect(find.byKey(const ValueKey('session-birth-month')), findsNothing);
  });
}
