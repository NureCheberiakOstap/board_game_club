import 'package:board_game_club/board_game_club.dart';

void main() {
  final today = DateTime.now().dateOnly;
  final games = onlyValid(parseAll(rawGames).games, today: today);
  print(buildReport(games, today: today));
}
