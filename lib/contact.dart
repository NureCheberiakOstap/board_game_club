/// Контактний телефон як поведінка, спільна для різних сутностей.
library;

import 'repository.dart';
import 'validation.dart';

/// Кількість цифр номера, які залишаються видимими після маскування.
const visibleDigits = 4;

/// Символ, яким закриваються приховані цифри.
const maskChar = '*';

/// Приховує середню частину номера [phone], залишаючи код оператора
/// і останні [visibleDigits] цифри.
String maskPhone(String phone) => phone.replaceAllMapped(phonePattern, (m) {
  final match = m as RegExpMatch;
  final operator = match.namedGroup('operator') ?? '';
  final number = match.namedGroup('number') ?? '';
  final hidden = maskChar * (number.length - visibleDigits);
  return '+380$operator$hidden${number.substring(hidden.length)}';
});

/// Додає сутності з телефоном перевірку й маскування номера.
mixin ContactPhone on Identifiable {
  /// Телефон, пов'язаний із сутністю.
  String get phone;

  /// Чи відповідає телефон формату `+380XXXXXXXXX`.
  bool get hasValidPhone => phonePattern.hasMatch(phone);

  /// Телефон із прихованими середніми цифрами.
  String get maskedPhone => maskPhone(phone);

  /// Рядок для списку контактів: ідентифікатор і замаскований телефон.
  String get contactLine => '$id: $maskedPhone';
}
