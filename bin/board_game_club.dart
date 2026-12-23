import 'package:board_game_club/board_game_club.dart';
import 'package:path/path.dart' as p;

Future<void> main() async {
  final today = DateTime.now().dateOnly;
  final store = JsonGameStore(defaultDataPath);
  await for (final (:number, :game, :error) in readGames(
    p.join('example', 'games.csv'),
    today: today,
  )) {
    if (game == null) {
      print('рядок $number: $error');
    } else {
      await store.add(game);
    }
  }
  print(buildReport(await store.loadAll(), today: today));
}
