import 'package:bedoon_kalaam/main.dart';
import 'package:bedoon_kalaam/models/item.dart';
import 'package:bedoon_kalaam/screens/home_screen.dart';
import 'package:bedoon_kalaam/services/audience_classification.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('first launch opens the game without an age screen', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({
      LegacyAudienceProfile.profileKey: true,
    });
    await tester.pumpWidget(const BedoonKalaamApp());
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('ready-button')), findsOneWidget);
    expect(find.byKey(const ValueKey('birth-month')), findsNothing);
    expect(find.byKey(const ValueKey('birth-year')), findsNothing);
    expect(
      (await SharedPreferences.getInstance()).containsKey(
        LegacyAudienceProfile.profileKey,
      ),
      isFalse,
    );

    await tester.tap(find.byIcon(Icons.settings_outlined));
    await tester.pump();
    expect(
      find.byKey(const ValueKey('adult-only-catalog-switch')),
      findsOneWidget,
    );
    expect(find.text('تطبيق بدون إعلانات'), findsOneWidget);
    expect(find.text('استعادة شراء سابق'), findsOneWidget);
    expect(find.text('سياسة الخصوصية'), findsOneWidget);
  });

  testWidgets('adult-only catalog requires a session check and resets', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(
      const MaterialApp(
        home: HomeScreen(
          initialItems: [Item('الحقيقة العارية', ItemCategory.movies)],
        ),
      ),
    );
    await tester.pump();

    final ready = find.byKey(const ValueKey('ready-button'));
    expect(
      tester
          .widget<ElevatedButton>(
            find.descendant(of: ready, matching: find.byType(ElevatedButton)),
          )
          .onPressed,
      isNull,
    );

    await tester.tap(find.byIcon(Icons.settings_outlined));
    await tester.pump();
    final adultSwitch = find.byKey(const ValueKey('adult-only-catalog-switch'));
    expect(tester.widget<SwitchListTile>(adultSwitch).value, isFalse);
    await tester.ensureVisible(adultSwitch);
    await tester.tap(adultSwitch);
    await tester.pumpAndSettle();
    expect(tester.widget<SwitchListTile>(adultSwitch).value, isFalse);
    expect(find.byKey(const ValueKey('session-birth-month')), findsOneWidget);
    expect(find.byKey(const ValueKey('session-birth-year')), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('session-birth-month')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('يناير').last);
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('session-birth-year')),
      '${DateTime.now().year - 25}',
    );
    await tester.tap(find.byKey(const ValueKey('session-age-continue')));
    await tester.pumpAndSettle();
    expect(tester.widget<SwitchListTile>(adultSwitch).value, isTrue);

    final preferences = await SharedPreferences.getInstance();
    expect(
      preferences.getKeys().where((key) => key.contains('birth')),
      isEmpty,
    );

    final closeButton = find.text('إغلاق');
    await tester.ensureVisible(closeButton);
    await tester.tap(closeButton);
    await tester.pumpAndSettle();
    await tester.tap(ready);
    await tester.pump();
    expect(find.text('الحقيقة العارية'), findsOneWidget);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await tester.pump();
    expect(find.text('الحقيقة العارية'), findsNothing);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.settings_outlined));
    await tester.pump();
    expect(tester.widget<SwitchListTile>(adultSwitch).value, isFalse);
  });

  testWidgets('an underage session stays in the family catalog', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(
      const MaterialApp(
        home: HomeScreen(
          initialItems: [
            Item('الحقيقة العارية', ItemCategory.movies),
            Item('بكار', ItemCategory.series),
          ],
        ),
      ),
    );
    await tester.pump();

    await tester.tap(find.byIcon(Icons.settings_outlined));
    await tester.pump();
    final adultSwitch = find.byKey(const ValueKey('adult-only-catalog-switch'));
    await tester.ensureVisible(adultSwitch);
    await tester.tap(adultSwitch);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('session-birth-month')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('يناير').last);
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('session-birth-year')),
      '${DateTime.now().year}',
    );
    await tester.tap(find.byKey(const ValueKey('session-age-continue')));
    await tester.pumpAndSettle();
    expect(tester.widget<SwitchListTile>(adultSwitch).value, isFalse);

    await tester.tap(find.text('حسناً'));
    await tester.pumpAndSettle();
    final closeButton = find.text('إغلاق');
    await tester.ensureVisible(closeButton);
    await tester.tap(closeButton);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('ready-button')));
    await tester.pump();
    expect(find.text('بكار'), findsOneWidget);
    expect(find.text('الحقيقة العارية'), findsNothing);
  });
}
