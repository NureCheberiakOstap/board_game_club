/// Форматування дат, тривалостей, телефонів і текстового звіту.
library;

import 'analytics.dart';
import 'game.dart';
import 'validation.dart';

/// Кількість цифр номера, які залишаються видимими після маскування.
const visibleDigits = 4;

/// Символ, яким закриваються приховані цифри.
const maskChar = '*';

/// Повертає кількість днів, що минули від додавання [game] до [today].
int ageInDays(Game game, DateTime today) =>
    today.difference(game.addedOn).inDays;

/// Форматує тривалість [duration] як `1 год 30 хв`.
String formatDuration(Duration duration) {
  final hours = duration.inHours;
  final minutes = duration.inMinutes.remainder(Duration.minutesPerHour);
  if (hours == 0) return '$minutes хв';
  if (minutes == 0) return '$hours год';
  return '$hours год $minutes хв';
}

/// Приховує середню частину номера [phone], залишаючи код оператора
/// і останні [visibleDigits] цифри.
String maskPhone(String phone) => phone.replaceAllMapped(phonePattern, (m) {
  final match = m as RegExpMatch;
  final operator = match.namedGroup('operator') ?? '';
  final number = match.namedGroup('number') ?? '';
  final hidden = maskChar * (number.length - visibleDigits);
  return '+380$operator$hidden${number.substring(hidden.length)}';
});

/// Формує текстовий звіт з [topCount] ігор, упорядкованих за складністю.
///
/// За замовчуванням найскладніші ігри йдуть першими; [ascending] змінює
/// напрям, а [separator] задає роздільник колонок.
String buildReport(
  List<Game> games, {
  required DateTime today,
  int topCount = 5,
  bool ascending = false,
  String separator = ' | ',
}) {
  final rows = sortedBy(
    games,
    (g) => g.complexity,
    ascending: ascending,
  ).take(topCount);
  final nextNumber = makeCounter();
  final buffer = StringBuffer()
    ..writeln('Звіт клубу настільних ігор на ${formatDate(today)}')
    ..writeln('Ігор у звіті: ${rows.length} з ${games.length}');

  for (final g in rows) {
    final columns = [
      '${nextNumber()}. ${g.title}',
      g.publisher,
      '${g.minPlayers}-${g.maxPlayers} гравців',
      formatDuration(Duration(minutes: g.playTimeMinutes)),
      'складність ${g.complexity.toStringAsFixed(1)}',
      'у клубі ${ageInDays(g, today)} дн.',
      maskPhone(g.ownerPhone),
    ];
    buffer.writeln(columns.join(separator));
  }
  return buffer.toString();
}

/// Форматує дату [date] як `ДД.ММ.РРРР`.
String formatDate(DateTime date) {
  final day = date.day.toString().padLeft(2, '0');
  final month = date.month.toString().padLeft(2, '0');
  return '$day.$month.${date.year}';
}
