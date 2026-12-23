/// Форматування дат, тривалостей, телефонів і текстового звіту.
library;

import '../model/extensions.dart';
import '../model/game.dart';
import 'analytics.dart';

/// Повертає кількість днів, що минули від додавання [game] до [today].
int ageInDays(Game game, DateTime today) => game.addedOn.daysUntil(today);

/// Форматує тривалість [duration] як `1 год 30 хв`.
String formatDuration(Duration duration) {
  final hours = duration.inHours;
  final minutes = duration.inMinutes.remainder(Duration.minutesPerHour);
  if (hours == 0) return '$minutes хв';
  if (minutes == 0) return '$hours год';
  return '$hours год $minutes хв';
}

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
    ..writeln('Звіт клубу настільних ігор на ${today.formatted}')
    ..writeln('Ігор у звіті: ${rows.length} з ${games.length}');

  for (final g in rows) {
    final columns = [
      '${nextNumber()}. ${g.title}',
      g.publisher,
      '${g.playersLabel} гравців',
      formatDuration(g.playTime),
      'складність ${g.complexity.toStringAsFixed(1)}',
      'у клубі ${ageInDays(g, today)} дн.',
      g.maskedPhone,
    ];
    buffer.writeln(columns.join(separator));
  }
  return buffer.toString();
}
