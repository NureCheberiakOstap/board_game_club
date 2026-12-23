/// Конвеєри обробки колекції ігор: фільтрація, агрегація, групування.
library;

import '../model/complexity.dart';
import '../model/game.dart';

/// Кількість гравців, з якої компанія вважається великою.
const partySize = 6;

/// Найбільша тривалість швидкої партії у хвилинах.
const quickGameMinutes = 30;

/// Повертає ігри з [games], у які можна зіграти компанією з [players] осіб.
Iterable<Game> playableBy(Iterable<Game> games, int players) =>
    games.where((g) => g.canBePlayedBy(players));

/// Перетворює ігри на короткі підписи виду `Назва (рік)`.
List<String> shortTitles(Iterable<Game> games) =>
    games.map((g) => '${g.title} (${g.year})').toList();

/// Обчислює середню складність ігор [games]; для порожньої колекції — 0.
double averageComplexity(Iterable<Game> games) {
  if (games.isEmpty) return 0;
  final total = games.map((g) => g.complexity).fold(0.0, (a, b) => a + b);
  return total / games.length;
}

/// Обчислює сумарну тривалість однієї партії в кожну з ігор [games].
Duration totalPlayTime(Iterable<Game> games) =>
    games.map((g) => g.playTime).fold(Duration.zero, (sum, d) => sum + d);

/// Повертає гру з найдовшою партією або `null` для порожньої колекції.
Game? longestGame(Iterable<Game> games) => games.fold<Game?>(
  null,
  (best, g) =>
      best == null || g.playTimeMinutes > best.playTimeMinutes ? g : best,
);

/// Повертає ігри з найкоротшою і найдовшою партією одним записом.
({Game? shortest, Game? longest}) playTimeExtremes(Iterable<Game> games) {
  final sorted = sortedBy(games, (g) => g.playTimeMinutes);
  return (shortest: sorted.firstOrNull, longest: sorted.lastOrNull);
}

/// Групує ігри [games] за видавцем.
Map<String, List<Game>> groupByPublisher(Iterable<Game> games) =>
    games.fold(<String, List<Game>>{}, (groups, g) {
      groups.putIfAbsent(g.publisher, () => []).add(g);
      return groups;
    });

/// Обчислює середню складність ігор кожного видавця.
Map<String, double> complexityByPublisher(Iterable<Game> games) => {
  for (final entry in groupByPublisher(games).entries)
    entry.key: averageComplexity(entry.value),
};

/// Повертає нову відсортовану копію [games] за ключем [key].
///
/// Напрям задається параметром [ascending]; вихідний список не змінюється.
List<Game> sortedBy<K extends Comparable<K>>(
  Iterable<Game> games,
  K Function(Game game) key, {
  bool ascending = true,
}) {
  final result = games.toList()
    ..sort((a, b) {
      final order = key(a).compareTo(key(b));
      return ascending ? order : -order;
    });
  return result;
}

/// Створює предикат, що відбирає ігри з партією довшою за [minutes].
bool Function(Game game) longerThan(int minutes) =>
    (game) => game.playTimeMinutes > minutes;

/// Створює лічильник, який при кожному виклику повертає наступне число.
int Function() makeCounter({int start = 1}) {
  var next = start;
  return () => next++;
}

/// Підбирає коротку рекомендацію для гри [game] зіставленням зі зразком.
String recommend(Game game) => switch (game) {
  Game(supportsSolo: true, level: ComplexityLevel.heavy) => 'соло-стратегія',
  Game(:final maxPlayers) when maxPlayers >= partySize =>
    'для великої компанії',
  Game(:final playTimeMinutes) when playTimeMinutes <= quickGameMinutes =>
    'швидка партія',
  Game(level: ComplexityLevel.light) => 'для новачків',
  Game() => 'на вечір',
};
