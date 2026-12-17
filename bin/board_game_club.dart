import 'package:board_game_club/game.dart';
import 'package:board_game_club/sample_data.dart';

void main() {
  printSection('1. Розбір вхідних рядків');
  final parsed = parseAll(rawGames);
  print('Рядків: ${rawGames.length}, розібрано ігор: ${parsed.games.length}');
  parsed.errors.forEach(print);
}

void printSection(String title) => print('\n=== $title ===');
