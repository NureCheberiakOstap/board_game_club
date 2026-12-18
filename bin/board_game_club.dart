import 'package:board_game_club/game.dart';
import 'package:board_game_club/sample_data.dart';
import 'package:board_game_club/validation.dart';

void main() {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);

  printSection('1. Розбір вхідних рядків');
  final parsed = parseAll(rawGames);
  print('Рядків: ${rawGames.length}, розібрано ігор: ${parsed.games.length}');
  parsed.errors.forEach(print);

  printSection('2. Перевірка діапазонів');
  for (final game in parsed.games) {
    final problems = validateGame(game, today: today);
    if (problems.isNotEmpty) {
      print('${game.title}: ${problems.join('; ')}');
    }
  }
  final games = onlyValid(parsed.games, today: today);
  print('Коректних ігор: ${games.length}');
}

void printSection(String title) => print('\n=== $title ===');
