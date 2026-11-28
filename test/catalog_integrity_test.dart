import 'package:bedoon_kalaam/data/item_repository.dart';
import 'package:bedoon_kalaam/models/item.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'the single bundled catalog contains unique family-play prompts',
    () async {
      final catalog = await ItemRepository.loadAll();
      final movies = catalog.where(
        (item) => item.category == ItemCategory.movies,
      );
      final series = catalog.where(
        (item) => item.category == ItemCategory.series,
      );

      expect(movies.length, 6962);
      expect(series.length, 4151);
      expect(catalog.length, 11113);
      expect(movies.map((item) => item.title).toSet().length, movies.length);
      expect(series.map((item) => item.title).toSet().length, series.length);
    },
  );
}
