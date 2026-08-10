enum ItemCategory { movies, series }

extension ItemCategoryX on ItemCategory {
  String get title => switch (this) {
        ItemCategory.movies => 'فيلم',
        ItemCategory.series => 'مسلسل',
      };

  String get emoji => switch (this) {
        ItemCategory.movies => '🎥',
        ItemCategory.series => '📺',
      };

  String get toggleLabel => switch (this) {
        ItemCategory.movies => 'أفلام',
        ItemCategory.series => 'مسلسلات',
      };
}

class Item {
  final String title;
  final ItemCategory category;

  const Item(this.title, this.category);
}
