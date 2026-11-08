import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;

import '../models/item.dart';
import 'child_safe_titles.dart';

/// Loads the movies and series word banks from the bundled JSON assets.
class ItemRepository {
  static List<Item>? _cache;

  static Future<List<Item>> loadAll() async {
    if (_cache != null) return _cache!;

    final movies = await _loadCategory(
      'assets/data/movies.json',
      ItemCategory.movies,
    );
    final series = await _loadCategory(
      'assets/data/series.json',
      ItemCategory.series,
    );

    _cache = [...movies, ...series];
    return _cache!;
  }

  static Future<List<Item>> loadForAudience({required bool isMinor}) async {
    return forAudience(await loadAll(), isMinor: isMinor);
  }

  static List<Item> forAudience(List<Item> items, {required bool isMinor}) {
    if (!isMinor) return items;
    return items.where(ChildSafeTitles.contains).toList(growable: false);
  }

  static Future<List<Item>> _loadCategory(
    String assetPath,
    ItemCategory category,
  ) async {
    final raw = await rootBundle.loadString(assetPath);
    final List<dynamic> titles = jsonDecode(raw) as List<dynamic>;
    return titles.map((title) => Item(title as String, category)).toList();
  }
}
