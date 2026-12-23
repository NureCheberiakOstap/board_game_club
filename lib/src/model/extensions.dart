/// Методи розширення вбудованих типів, корисні для обліку ігор.
library;

/// Слово, з якого складається ідентифікатор: літери й цифри будь-якої мови.
final _wordPattern = RegExp(r'[\p{L}\p{N}]+', unicode: true);

/// Розширення [DateTime] для роботи з датами без часу.
extension ClubDate on DateTime {
  /// Дата без години, хвилин і секунд.
  DateTime get dateOnly => DateTime(year, month, day);

  /// Дата у форматі `ДД.ММ.РРРР`.
  String get formatted {
    final dd = day.toString().padLeft(2, '0');
    final mm = month.toString().padLeft(2, '0');
    return '$dd.$mm.$year';
  }

  /// Дата у форматі `РРРР-ММ-ДД`, як у вхідних рядках і JSON.
  String get isoDate {
    final yyyy = year.toString().padLeft(4, '0');
    final mm = month.toString().padLeft(2, '0');
    final dd = day.toString().padLeft(2, '0');
    return '$yyyy-$mm-$dd';
  }

  /// Кількість повних днів від цієї дати до [other]; від'ємна, якщо [other]
  /// раніше.
  int daysUntil(DateTime other) => other.difference(this).inDays;
}

/// Розширення [String] для побудови ідентифікаторів.
extension Slug on String {
  /// Рядок у нижньому регістрі зі словами через дефіс: `Брасс. Бірмінгем`
  /// перетворюється на `брасс-бірмінгем`.
  String get slug =>
      _wordPattern.allMatches(toLowerCase()).map((m) => m[0]).join('-');
}
