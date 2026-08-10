import 'item.dart';

class CategorySettings {
  final bool movies;
  final bool series;

  const CategorySettings({this.movies = true, this.series = true});

  bool isEnabled(ItemCategory category) {
    return switch (category) {
      ItemCategory.movies => movies,
      ItemCategory.series => series,
    };
  }

  CategorySettings toggled(ItemCategory category) {
    return switch (category) {
      ItemCategory.movies => CategorySettings(movies: !movies, series: series),
      ItemCategory.series => CategorySettings(movies: movies, series: !series),
    };
  }

  bool get hasAnyEnabled => movies || series;
}
