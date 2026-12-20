/// Примірники ігор клубу та їхні стани.
library;

import 'dart:math';

import 'game.dart';
import 'report.dart';

/// Штраф за кожен день прострочення повернення, грн.
const dailyPenalty = 20;

/// За скільки днів до повернення нагадувати членові клубу.
const reminderDays = 2;

/// Стан фізичного примірника гри.
sealed class const CopyStatus() {
  /// Конструктор для підтипів.
  this;

  /// Чи можна зараз видати примірник.
  bool get canBeLent;

  /// Повертає опис стану на дату [today].
  String describe(DateTime today);
}

/// Примірник стоїть на полиці клубу.
final class const Available() extends CopyStatus {
  /// Створює стан «на полиці».
  this;

  @override
  bool get canBeLent => true;

  @override
  String describe(DateTime today) => 'на полиці';
}

/// Примірник видано членові клубу до дати [dueDate].
final class const Borrowed(
  /// Ідентифікатор члена клубу, який узяв гру.
  final String memberId,

  /// Дата, до якої гру треба повернути.
  final DateTime dueDate,
) extends CopyStatus {
  /// Створює стан «видано».
  this;

  @override
  bool get canBeLent => false;

  @override
  String describe(DateTime today) =>
      'видано $memberId до ${formatDate(dueDate)}';
}

/// Примірник у ремонті з причини [reason].
final class const InRepair(
  /// Причина ремонту.
  final String reason,
) extends CopyStatus {
  /// Створює стан «у ремонті».
  this;

  @override
  bool get canBeLent => false;

  @override
  String describe(DateTime today) => 'у ремонті: $reason';
}

/// Фізичний примірник гри [game] з інвентарним номером [id].
class const GameCopy(
  /// Інвентарний номер примірника.
  final String id,

  /// Гра, до якої належить примірник.
  final Game game,

  /// Поточний стан примірника.
  final CopyStatus status,
) {
  /// Створює примірник у заданому стані.
  this;

  /// Повертає новий примірник, виданий [memberId] до [dueDate].
  GameCopy lend(String memberId, DateTime dueDate) =>
      GameCopy(id, game, Borrowed(memberId, dueDate));

  @override
  String toString() => 'GameCopy($id, ${game.title})';
}

/// Обчислює штраф за станом [status] на дату [today].
int penalty(CopyStatus status, DateTime today) => switch (status) {
  Available() || InRepair() => 0,
  Borrowed(:final dueDate) =>
    max(0, today.difference(dueDate).inDays) * dailyPenalty,
};

/// Формує нагадування для примірника [copy] або `null`, якщо воно не потрібне.
String? reminder(GameCopy copy, DateTime today) => switch (copy.status) {
  Borrowed(:final memberId, :final dueDate) when dueDate.isBefore(today) =>
    '$memberId: прострочено повернення «${copy.game.title}»',
  Borrowed(:final memberId, :final dueDate)
      when dueDate.difference(today).inDays <= reminderDays =>
    '$memberId: скоро повернути «${copy.game.title}»',
  InRepair(:final reason) => '${copy.id}: перевірити ремонт ($reason)',
  Borrowed() || Available() => null,
};
