// Basic smoke test for the Bedoon Kalaam app.

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:bedoon_kalaam/main.dart';
import 'package:bedoon_kalaam/models/item.dart';
import 'package:bedoon_kalaam/screens/home_screen.dart';
import 'package:bedoon_kalaam/services/demo_access_session.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('Home screen starts with Ready and hides Skip', (tester) async {
    await tester.pumpWidget(const BedoonKalaamApp());
    await tester.pumpAndSettle();

    expect(find.text('هل أنت جاهز؟'), findsNothing);
    expect(find.byKey(const ValueKey('ready-button')), findsOneWidget);
    expect(find.byKey(const ValueKey('skip-button')), findsNothing);
    expect(find.text('اقتراح آخر'), findsNothing);
  });

  testWidgets('A new title waits for the player before starting the timer', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(320, 568));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      const MaterialApp(
        home: HomeScreen(
          initialItems: [
            Item('علاء الدين', ItemCategory.movies),
            Item('سندريلا', ItemCategory.movies),
          ],
        ),
      ),
    );
    await tester.pump();

    final readyButton = find.byKey(const ValueKey('ready-button'));
    final skipButton = find.byKey(const ValueKey('skip-button'));
    final settingsIcon = find.byIcon(Icons.settings_outlined);

    expect(skipButton, findsNothing);

    await tester.tap(readyButton);
    await tester.pump();
    expect(tester.takeException(), isNull);

    expect(skipButton, findsOneWidget);
    expect(
      tester.getCenter(skipButton).dx,
      greaterThan(tester.getCenter(settingsIcon).dx),
    );

    expect(find.text('جاهز'), findsOneWidget);
    expect(find.text('تخطي'), findsOneWidget);
    expect(find.byIcon(Icons.play_arrow_rounded), findsOneWidget);
    expect(find.byIcon(Icons.skip_next_rounded), findsOneWidget);
    expect(find.text('2:00'), findsOneWidget);
    final firstTitle = find.text('علاء الدين').evaluate().isNotEmpty
        ? 'علاء الدين'
        : 'سندريلا';

    await tester.pump(const Duration(seconds: 2));
    expect(find.text('2:00'), findsOneWidget);

    await tester.tap(skipButton);
    await tester.pump();
    expect(tester.takeException(), isNull);

    expect(find.text('جاهز'), findsOneWidget);
    expect(find.text('تخطي'), findsOneWidget);
    expect(find.text('2:00'), findsOneWidget);
    expect(find.text(firstTitle), findsNothing);

    await tester.tap(find.text('جاهز'));
    await tester.pump(const Duration(seconds: 1));
    expect(tester.takeException(), isNull);

    expect(find.text('1:59'), findsOneWidget);
    expect(find.text('تخطي'), findsOneWidget);
    expect(find.text('جاهز'), findsNothing);
    expect(find.text('اقتراح آخر'), findsNothing);

    await tester.tap(skipButton);
    await tester.pump();

    expect(find.text('جاهز'), findsOneWidget);
    expect(find.text('تخطي'), findsOneWidget);
    expect(find.text('2:00'), findsOneWidget);
  });

  testWidgets(
    'An active round keeps the screen awake only while foregrounded',
    (tester) async {
      final screenAwakeChanges = <bool>[];
      await tester.pumpWidget(
        MaterialApp(
          home: HomeScreen(
            initialItems: const [Item('علاء الدين', ItemCategory.movies)],
            screenAwakeToggle: (enabled) async {
              screenAwakeChanges.add(enabled);
            },
          ),
        ),
      );
      await tester.pump();

      await tester.tap(find.byKey(const ValueKey('ready-button')));
      await tester.pump();
      expect(screenAwakeChanges, isEmpty);

      await tester.tap(find.byKey(const ValueKey('ready-button')));
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('1:59'), findsOneWidget);
      expect(screenAwakeChanges, [true]);

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      await tester.pump(const Duration(seconds: 10));
      expect(find.text('1:59'), findsOneWidget);
      expect(screenAwakeChanges, [true, false]);

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('1:58'), findsOneWidget);
      expect(screenAwakeChanges, [true, false, true]);

      await tester.tap(find.byKey(const ValueKey('skip-button')));
      await tester.pump();
      expect(screenAwakeChanges, [true, false, true, false]);

      await tester.tap(find.byKey(const ValueKey('ready-button')));
      await tester.pump();
      expect(screenAwakeChanges, [true, false, true, false, true]);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      expect(screenAwakeChanges, [true, false, true, false, true, false]);
    },
  );

  testWidgets('The screen can sleep again when a round finishes', (
    tester,
  ) async {
    final screenAwakeChanges = <bool>[];
    await tester.pumpWidget(
      MaterialApp(
        home: HomeScreen(
          initialItems: const [Item('علاء الدين', ItemCategory.movies)],
          screenAwakeToggle: (enabled) async {
            screenAwakeChanges.add(enabled);
          },
        ),
      ),
    );
    await tester.pump();

    await tester.tap(find.byKey(const ValueKey('ready-button')));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('ready-button')));
    await tester.pump();
    expect(screenAwakeChanges, [true]);

    await tester.pump(const Duration(minutes: 2));
    await tester.pump();
    expect(screenAwakeChanges, [true, false]);
    expect(find.text('انتهى الوقت!'), findsOneWidget);
  });

  testWidgets('Settings offers ad removal and purchase restoration', (
    tester,
  ) async {
    await tester.pumpWidget(const BedoonKalaamApp());
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.settings_outlined));
    await tester.pump();

    expect(find.text('تطبيق بدون إعلانات'), findsOneWidget);
    expect(find.text('استعادة شراء سابق'), findsOneWidget);
    expect(find.text('رمز العرض التوضيحي'), findsNothing);
  });

  testWidgets('Remove Ads displays the store price in its original order', (
    tester,
  ) async {
    for (final (price, currencyStart, currencyEnd, amountStart, amountEnd) in [
      ('AED 7.99', 0, 3, 4, 8),
      (r'$1.99', 0, 1, 1, 5),
    ]) {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Directionality(
              textDirection: TextDirection.rtl,
              child: Center(child: RemoveAdsButtonLabel(price: price)),
            ),
          ),
        ),
      );

      final priceText = find.text(price);
      final label = find.text('إزالة الإعلانات —');
      expect(priceText, findsOneWidget);
      expect(
        tester.getTopLeft(priceText).dx,
        lessThan(tester.getTopLeft(label).dx),
      );

      final paragraph = tester.renderObject<RenderParagraph>(priceText);
      final currency = paragraph.getBoxesForSelection(
        TextSelection(baseOffset: currencyStart, extentOffset: currencyEnd),
      );
      final amount = paragraph.getBoxesForSelection(
        TextSelection(baseOffset: amountStart, extentOffset: amountEnd),
      );
      expect(currency.single.left, lessThan(amount.single.left));
    }
  });

  testWidgets('review code previews ad-free mode without claiming a purchase', (
    tester,
  ) async {
    final session = DemoAccessSession(reviewCode: 'ABC234DEF567GHI890JK');
    await tester.pumpWidget(
      MaterialApp(
        home: HomeScreen(
          initialItems: const [Item('علاء الدين', ItemCategory.movies)],
          demoAccessSession: session,
        ),
      ),
    );
    await tester.pump();

    expect(find.byKey(const ValueKey('demo-mode-banner')), findsNothing);
    await tester.tap(find.byIcon(Icons.settings_outlined));
    await tester.pump();
    expect(find.text('رمز العرض التوضيحي'), findsOneWidget);

    final codeInput = find.byKey(const ValueKey('demo-code-input'));
    final activateButton = find.byKey(const ValueKey('demo-code-activate'));
    await tester.ensureVisible(codeInput);
    await tester.enterText(codeInput, 'INVALID');
    await tester.ensureVisible(activateButton);
    await tester.tap(activateButton);
    await tester.pump();
    expect(session.isActive, isFalse);
    expect(
      find.text('الرمز غير صحيح. تحقق منه وحاول مرة أخرى.'),
      findsOneWidget,
    );

    await tester.enterText(codeInput, 'abc234def567ghi890jk');
    await tester.ensureVisible(activateButton);
    await tester.tap(activateButton);
    await tester.pump();
    expect(session.isActive, isTrue);
    expect(find.byKey(const ValueKey('demo-mode-banner')), findsOneWidget);
    expect(find.text('عرض توضيحي: بدون إعلانات'), findsOneWidget);
    expect(find.text('مؤقت لهذه الجلسة، وليس شراءً'), findsOneWidget);
    expect(find.text('تطبيق بدون إعلانات'), findsNothing);
    expect(find.text('تمت إزالة الإعلانات'), findsNothing);

    final deactivateButton = find.byKey(const ValueKey('demo-code-deactivate'));
    await tester.ensureVisible(deactivateButton);
    await tester.tap(deactivateButton);
    await tester.pump();
    expect(session.isActive, isFalse);
    expect(find.byKey(const ValueKey('demo-mode-banner')), findsNothing);
    expect(find.byKey(const ValueKey('demo-code-input')), findsOneWidget);
    expect(find.text('تطبيق بدون إعلانات'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    session.dispose();
  });

  testWidgets('Privacy policy is always accessible from settings', (
    tester,
  ) async {
    await tester.pumpWidget(const BedoonKalaamApp());
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.settings_outlined));
    await tester.pump();
    final policyButton = find.text('سياسة الخصوصية');
    await tester.ensureVisible(policyButton);
    await tester.tap(policyButton);
    await tester.pumpAndSettle();

    expect(find.text('سياسة الخصوصية لتطبيق «بدون كلام»'), findsOneWidget);
    expect(find.text('العربية'), findsOneWidget);
    expect(find.text('English'), findsOneWidget);

    await tester.tap(find.text('English'));
    await tester.pumpAndSettle();
    expect(find.text('Privacy Policy for Bedoon Kalaam'), findsOneWidget);
  });

  testWidgets('Settings scrolls on a short screen', (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 600));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(const BedoonKalaamApp());
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.settings_outlined));
    await tester.pump();

    final settingsScrollView = find.byKey(
      const ValueKey('settings-scroll-view'),
    );
    final scrollable = find
        .descendant(of: settingsScrollView, matching: find.byType(Scrollable))
        .first;

    expect(scrollable, findsOneWidget);
    expect(tester.state<ScrollableState>(scrollable).position.pixels, 0);

    await tester.drag(settingsScrollView, const Offset(0, -300));
    await tester.pumpAndSettle();

    expect(
      tester.state<ScrollableState>(scrollable).position.pixels,
      greaterThan(0),
    );
  });
}
