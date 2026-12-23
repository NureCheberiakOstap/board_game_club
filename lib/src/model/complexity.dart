/// Рівні складності гри.
library;

/// Рівень складності гри за шкалою 1.0–5.0.
enum ComplexityLevel(this.label, this.lowerBound) {
  /// Легка гра, підходить новачкам.
  light('легка', 1.0),

  /// Гра середньої складності.
  medium('середня', 2.0),

  /// Складна гра для досвідчених гравців.
  heavy('складна', 3.0);

  /// Назва рівня українською.
  final String label;

  /// Найменше значення складності, з якого починається рівень.
  final double lowerBound;

  /// Повертає рівень, до якого належить значення [complexity].
  static ComplexityLevel of(double complexity) => values.lastWhere(
    (level) => complexity >= level.lowerBound,
    orElse: () => light,
  );

  /// Чи підходить гра цього рівня гравцеві з рівнем [experience].
  bool suits(ComplexityLevel experience) => index <= experience.index;
}
