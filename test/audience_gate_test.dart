import 'package:bedoon_kalaam/main.dart';
import 'package:bedoon_kalaam/models/item.dart';
import 'package:bedoon_kalaam/screens/home_screen.dart';
import 'package:bedoon_kalaam/services/audience_profile_store.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('age entry is neutral, required, and precedes the game', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const BedoonKalaamApp());
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('birth-month')), findsOneWidget);
    expect(find.byKey(const ValueKey('birth-year')), findsOneWidget);
    expect(find.byKey(const ValueKey('ready-button')), findsNothing);
    expect(find.text('طفل'), findsNothing);
    expect(find.text('بالغ'), findsNothing);

    await tester.tap(find.text('سياسة الخصوصية'));
    await tester.pumpAndSettle();
    expect(find.text('سياسة الخصوصية لتطبيق «بدون كلام»'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('age-continue')));
    await tester.pump();
    expect(find.text('اختر شهر وسنة ميلاد صحيحين.'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('birth-month')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('يناير').last);
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const ValueKey('birth-year')),
      '${DateTime.now().year}',
    );

    await tester.tap(find.byKey(const ValueKey('age-continue')));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('ready-button')), findsOneWidget);
    expect(await const AudienceProfileStore().readIsMinor(), isTrue);

    await tester.tap(find.byIcon(Icons.settings_outlined));
    await tester.pump();
    expect(find.text('تطبيق بدون إعلانات'), findsNothing);
    expect(find.text('الإبلاغ عن مشكلة'), findsNothing);
    expect(find.text('سياسة الخصوصية'), findsOneWidget);

    final aboutButton = find.text('حول التطبيق');
    await tester.ensureVisible(aboutButton);
    await tester.tap(aboutButton);
    await tester.pumpAndSettle();
    expect(
      find.text('مؤثر انتهاء الوقت: MLG Air Horn — CC BY 4.0'),
      findsOneWidget,
    );
    expect(
      find.widgetWithText(
        TextButton,
        'مؤثر انتهاء الوقت: MLG Air Horn — CC BY 4.0',
      ),
      findsNothing,
    );
  });

  testWidgets(
    'adult profile starts family-safe and requires adult-only switch',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      await tester.pumpWidget(
        const MaterialApp(
          home: HomeScreen(
            isMinor: false,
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
      final adultSwitch = find.byKey(
        const ValueKey('adult-only-catalog-switch'),
      );
      expect(tester.widget<SwitchListTile>(adultSwitch).value, isFalse);
      await tester.ensureVisible(adultSwitch);
      await tester.tap(adultSwitch);
      await tester.pumpAndSettle();
      expect(tester.widget<SwitchListTile>(adultSwitch).value, isFalse);
      expect(find.byKey(const ValueKey('session-birth-month')), findsOneWidget);
      expect(find.byKey(const ValueKey('session-birth-year')), findsOneWidget);
      expect(
        tester
            .widget<TextField>(find.byKey(const ValueKey('session-birth-year')))
            .controller!
            .text,
        isEmpty,
      );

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

      await tester.tap(adultSwitch);
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('session-birth-month')), findsOneWidget);
      expect(
        tester
            .widget<TextField>(find.byKey(const ValueKey('session-birth-year')))
            .controller!
            .text,
        isEmpty,
      );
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
    },
  );

  testWidgets('minor profile cannot select the full catalog', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(
      const MaterialApp(
        home: HomeScreen(
          isMinor: true,
          initialItems: [
            Item('الحقيقة العارية', ItemCategory.movies),
            Item('بكار', ItemCategory.series),
          ],
        ),
      ),
    );
    await tester.pump();

    await tester.tap(find.byKey(const ValueKey('ready-button')));
    await tester.pump();
    expect(find.text('بكار'), findsOneWidget);
    expect(find.text('الحقيقة العارية'), findsNothing);

    await tester.tap(find.byIcon(Icons.settings_outlined));
    await tester.pump();
    expect(
      find.byKey(const ValueKey('adult-only-catalog-switch')),
      findsNothing,
    );
  });
}
