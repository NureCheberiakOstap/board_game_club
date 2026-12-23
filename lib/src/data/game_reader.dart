/// Потокове читання ігор із текстового файлу.
library;

import 'dart:convert';
import 'dart:io';

import '../model/game.dart';
import '../model/validation.dart';

/// Результат розбору одного рядка файлу: номер рядка і гра або помилка.
typedef GameLine = ({int number, Game? game, String? error});

/// Читає файл [path] рядок за рядком і видає результат розбору кожного.
///
/// Файл не завантажується в пам'ять цілком: `openRead` видає його
/// частинами, які проходять через декодер UTF-8 і [LineSplitter]. Порожні
/// рядки пропускаються, а гра, що не пройшла перевірку на дату [today],
/// повертається як помилка.
Stream<GameLine> readGames(String path, {required DateTime today}) async* {
  final lines = File(path)
      .openRead()
      .transform(utf8.decoder)
      .transform(const LineSplitter());
  var number = 0;
  await for (final line in lines) {
    number++;
    if (line.trim().isEmpty) continue;
    yield _check(number, parseLine(line), today);
  }
}

GameLine _check(int number, ParseResult result, DateTime today) {
  final (:game, :error) = result;
  if (game == null) return (number: number, game: null, error: error);
  final problems = validateGame(game, today: today);
  return problems.isEmpty
      ? (number: number, game: game, error: null)
      : (number: number, game: null, error: problems.join('; '));
}
