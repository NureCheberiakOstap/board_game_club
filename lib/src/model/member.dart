/// Член клубу настільних ігор.
library;

import 'contact.dart';
import 'repository.dart';

/// Член клубу, який бере ігри додому і приносить власні.
class const Member(
  /// Ідентифікатор члена клубу, наприклад `M-01`.
  @override final String id,

  /// Ім'я та прізвище.
  final String name,

  /// Мобільний телефон.
  @override final String phone,
) extends Identifiable with ContactPhone {
  /// Створює члена клубу.
  this;

  @override
  String toString() => 'Member($id, $name)';
}
