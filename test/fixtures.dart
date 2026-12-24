import 'package:board_game_club/board_game_club.dart';

const azulLine = 'Азул;Plan B Games;2-4;45;1.8;2017;2023-08-19;+380937778899';
const wingsLine =
    'Крила;Stonemaier Games;1-5;70;2.4;2019;2024-05-17;+380502223344';

final azul = Game.fromCsv(azulLine);
final wings = Game.fromCsv(wingsLine);
final today = DateTime(2026, 12, 23);

class MemoryGameStore(Iterable<Game> games) implements GameStore {
  final _games = Repository<Game>()..addAll(games);

  @override
  Future<List<Game>> loadAll() async => _games.all.toList();

  @override
  Future<Game?> load(String id) async => _games.findById(id);

  @override
  Future<bool> add(Game game) async {
    if (_games.findById(game.id) != null) return false;
    _games.add(game);
    return true;
  }

  @override
  Future<void> saveAll(Iterable<Game> games) async => _games.addAll(games);
}
