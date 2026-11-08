import '../models/item.dart';

/// Prompts omitted from the family pool after a title-only wording review.
/// This filters the words displayed in the game, not the underlying movies
/// or series. The full catalog remains available for adult-only play.
class ChildSafeTitles {
  ChildSafeTitles._();

  static const excludedMovies = <String>{
    'الحقيقة العارية',
    'حرام الجسد',
    'عبيد الجسد',
    'الرغبة',
    'الرغبة والثمن',
    'الرغبة والضياع',
    'جواز عرفي',
    'علاقة خطرة',
    'صائد النساء',
    'سوق النساء',
    'نساء محرمات',
    'الجنس اللطيف',
    'جنس ناعم',
    'الراقصة والحانوتي',
    'الراقصة والسجان',
    'الراقصة والسياسي',
    'الراقصة والطبال',
    'البار',
    'عالبار',
    'الكاس واحد',
    'برشامة',
    'عزبة أبو حشيش',
    'الدخان',
    'حتى لا يطير الدخان',
    'دخان بلا نار',
    'صور أخرى للدخان',
    'صعب، وسخ، خطير',
    'الزفت',
    'رومنزفت',
    'مسرحية ليلة زفتة',
    'إنتهى الدرس يا غبي',
    'الولد الغبي',
    'زكي غبي جدًا',
    'غبي ع الزيرو',
    'غبي منه فيه',
    'مطلوب غبي فورا',
  };

  static const excludedSeries = <String>{
    'أرواح عارية',
    'القاصرات',
    'النزوة',
    'تحت السن',
    'جواري بلا قيود',
    'زواج بالإكراه',
    'عذراء',
    'لست جارية',
    'ما ملكت أيمانكم',
    'مطلقات صغيرات',
    'الباطنية',
    'الحشاشين',
    'الكيف',
    'المصحه',
    'مواطن ملعون أبو خيري',
  };

  static bool contains(Item item) => switch (item.category) {
    ItemCategory.movies => !excludedMovies.contains(item.title),
    ItemCategory.series => !excludedSeries.contains(item.title),
  };
}
