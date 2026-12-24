/// Відмови під час отримання довідки з мережі.
library;

/// Причина, з якої довідку про гру не отримано.
sealed class const ArticleException(
  /// Пояснення для користувача.
  final String message,
) implements Exception {
  /// Створює відмову з поясненням [message].
  this;

  @override
  String toString() => message;
}

/// Перший рівень: з'єднання немає або сервіс не відповів вчасно.
final class const ConnectionFailure(super.message) extends ArticleException {
  /// Створює відмову з'єднання.
  this;
}

/// Другий рівень: сервіс відповів кодом [statusCode] поза діапазоном 2xx.
final class const StatusFailure(
  /// Код відповіді HTTP.
  final int statusCode,
  super.message,
) extends ArticleException {
  /// Створює відмову з кодом відповіді.
  this;
}

/// Третій рівень: код успішний, але тіло відповіді некоректне.
final class const BodyFailure(super.message) extends ArticleException {
  /// Створює відмову розбору відповіді.
  this;
}
