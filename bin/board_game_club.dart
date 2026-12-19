import 'package:board_game_club/analytics.dart';
import 'package:board_game_club/game.dart';
import 'package:board_game_club/report.dart';
import 'package:board_game_club/sample_data.dart';
import 'package:board_game_club/validation.dart';

const companySize = 2;
const longGameMinutes = 90;

void main() {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);

  printSection('1. Розбір вхідних рядків');
  final parsed = parseAll(rawGames);
  print('Рядків: ${rawGames.length}, розібрано ігор: ${parsed.games.length}');
  parsed.errors.forEach(print);
  print(parsed.games.first);
  final first = Game.cached(rawGames.first);
  print(
    "Game.cached повертає той самий об'єкт: "
    '${identical(first, Game.cached(rawGames.first))}',
  );
  final copies = {Game.fromCsv(rawGames.first), Game.fromCsv(rawGames.first)};
  print('Дві окремо розібрані копії в Set: ${copies.length}');

  printSection('2. Перевірка діапазонів');
  for (final game in parsed.games) {
    final problems = validateGame(game, today: today);
    if (problems.isNotEmpty) {
      print('${game.title}: ${problems.join('; ')}');
    }
  }
  final games = onlyValid(parsed.games, today: today);
  print('Коректних ігор: ${games.length}');

  printSection('3. Конвеєри обробки');
  final forTwo = shortTitles(playableBy(games, companySize));
  print('Ігри на $companySize гравців: ${forTwo.join(', ')}');
  print('Середня складність: ${averageComplexity(games).toStringAsFixed(2)}');
  print('Сумарний час партій: ${formatDuration(totalPlayTime(games))}');
  final longest = longestGame(games);
  if (longest != null) {
    print('Найдовша партія: ${longest.title} — ${longest.playTimeMinutes} хв');
  }
  final isLong = longerThan(longGameMinutes);
  print('Ігор довших за $longGameMinutes хв: ${games.where(isLong).length}');

  printSection('4. Групування за видавцем');
  final byPublisher = groupByPublisher(games);
  final complexity = complexityByPublisher(games);
  for (final publisher in byPublisher.keys) {
    final count = byPublisher[publisher]?.length ?? 0;
    final average = complexity[publisher]?.toStringAsFixed(2);
    print('$publisher: ігор $count, середня складність $average');
  }

  printSection('5. Сортування');
  final byYear = sortedBy(games, (g) => g.year);
  print('За роком (зростання): ${shortTitles(byYear).join(', ')}');
  final byTime = sortedBy(games, (g) => g.playTimeMinutes, ascending: false);
  print('За тривалістю (спадання): ${shortTitles(byTime).join(', ')}');

  printSection('6. Звіт');
  print(buildReport(games, today: today));
  print(buildReport(games, today: today, topCount: 3, ascending: true));
}

void printSection(String title) => print('\n=== $title ===');
