import 'package:bedoon_kalaam/data/child_safe_titles.dart';
import 'package:bedoon_kalaam/data/item_repository.dart';
import 'package:bedoon_kalaam/models/item.dart';
import 'package:bedoon_kalaam/services/audience_profile_store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('the eighteenth birthday month stays in the protected audience', () {
    final today = DateTime(2026, 11, 6);

    expect(
      AudienceClassification.isMinorForBirthMonth(
        year: 2008,
        month: 12,
        today: today,
      ),
      isTrue,
    );
    expect(
      AudienceClassification.isMinorForBirthMonth(
        year: 2008,
        month: 11,
        today: today,
      ),
      isTrue,
    );
    expect(
      AudienceClassification.isMinorForBirthMonth(
        year: 2008,
        month: 10,
        today: today,
      ),
      isFalse,
    );
    expect(
      AudienceClassification.isMinorForBirthMonth(
        year: 2009,
        month: 1,
        today: today,
      ),
      isTrue,
    );
    expect(
      AudienceClassification.isMinorForBirthMonth(
        year: 2007,
        month: 12,
        today: today,
      ),
      isFalse,
    );
    expect(
      AudienceClassification.isMinorForBirthMonth(
        year: 2026,
        month: 12,
        today: today,
      ),
      isNull,
    );
    expect(
      AudienceClassification.isMinorForBirthMonth(
        year: null,
        month: 1,
        today: today,
      ),
      isNull,
    );
  });

  test('only the derived minor flag is persisted', () async {
    SharedPreferences.setMockInitialValues({});
    const store = AudienceProfileStore();

    expect(await store.readIsMinor(), isNull);
    await store.saveIsMinor(true);

    final preferences = await SharedPreferences.getInstance();
    expect(preferences.getKeys(), {AudienceProfileStore.profileKey});
    expect(await store.readIsMinor(), isTrue);
  });

  test(
    'the family pool excludes exactly 51 reviewed prompts from both categories',
    () async {
      final catalog = await ItemRepository.loadAll();
      final childPool = ItemRepository.forAudience(catalog, isMinor: true);
      final adultPool = ItemRepository.forAudience(catalog, isMinor: false);

      expect(catalog.length, 11794);
      expect(adultPool.length, catalog.length);
      expect(ChildSafeTitles.excludedMovies.length, 36);
      expect(ChildSafeTitles.excludedSeries.length, 15);
      expect(childPool.length, 11743);
      expect(childPool.every(ChildSafeTitles.contains), isTrue);
      expect(
        childPool.where((item) => item.category == ItemCategory.movies).length,
        7460,
      );
      expect(
        childPool.where((item) => item.category == ItemCategory.series).length,
        4283,
      );

      for (final title in ChildSafeTitles.excludedMovies) {
        final matches = catalog
            .where(
              (item) =>
                  item.category == ItemCategory.movies && item.title == title,
            )
            .toList();
        expect(
          matches.length,
          1,
          reason: 'Reviewed movie title must occur exactly once: $title',
        );
        expect(childPool.contains(matches.single), isFalse);
        expect(adultPool.contains(matches.single), isTrue);
      }
      for (final title in ChildSafeTitles.excludedSeries) {
        final matches = catalog
            .where(
              (item) =>
                  item.category == ItemCategory.series && item.title == title,
            )
            .toList();
        expect(
          matches.length,
          1,
          reason: 'Reviewed series title must occur exactly once: $title',
        );
        expect(childPool.contains(matches.single), isFalse);
        expect(adultPool.contains(matches.single), isTrue);
      }

      final injected = ItemRepository.forAudience(const [
        Item('الحقيقة العارية', ItemCategory.movies),
        Item('بكار', ItemCategory.series),
      ], isMinor: true);
      expect(injected.map((item) => item.title), ['بكار']);
    },
  );
}
