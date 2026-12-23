/// Імітаційне моделювання ігрових вечорів клубу.
library;

import 'dart:math';

import '../model/game.dart';

/// Тривалість одного ігрового вечора у хвилинах.
const eveningMinutes = 240;

/// Найменша кількість гравців на вечорі.
const minGuests = 2;

/// Найбільша кількість гравців на вечорі.
const maxGuests = 6;

/// Скільки разів поспіль можна не знайти гру, перш ніж завершити вечір.
const maxMisses = 5;

/// Скільки разів у поточному ізоляті запускалося моделювання.
///
/// Глобальна змінна для експерименту з ізолятами: кожен ізолят має власну
/// копію, тож зміни в [Isolate.run] не видно в головному ізоляті.
var simulationRuns = 0;

/// Підсумок моделювання: кількість партій кожної гри та вечорів.
class const SimulationResult(
  /// Кількість змодельованих вечорів.
  final int evenings,

  /// Кількість партій за назвою гри.
  final Map<String, int> plays,
) {
  /// Створює підсумок моделювання.
  this;

  /// Загальна кількість партій.
  int get totalPlays => plays.values.fold(0, (sum, n) => sum + n);

  /// Середня кількість партій за вечір.
  double get playsPerEvening => totalPlays / evenings;

  /// Найпопулярніші [count] ігор у порядку спадання кількості партій.
  List<MapEntry<String, int>> top(int count) =>
      (plays.entries.toList()..sort((a, b) => b.value.compareTo(a.value)))
          .take(count)
          .toList();
}

/// Моделює [evenings] ігрових вечорів з іграми [games].
///
/// На кожен вечір приходить випадкова кількість гравців, і вони грають у
/// випадкові ігри, що підходять за складом і вміщуються в залишок часу.
/// Однакове [seed] дає однаковий результат.
SimulationResult simulateEvenings(
  List<Game> games, {
  required int evenings,
  int seed = 14,
}) {
  simulationRuns++;
  final random = Random(seed);
  final counts = List<int>.filled(games.length, 0);

  for (var evening = 0; evening < evenings; evening++) {
    final guests = minGuests + random.nextInt(maxGuests - minGuests + 1);
    var minutesLeft = eveningMinutes;
    var misses = 0;
    while (misses < maxMisses) {
      final index = random.nextInt(games.length);
      final game = games[index];
      if (game.canBePlayedBy(guests) && game.playTimeMinutes <= minutesLeft) {
        counts[index]++;
        minutesLeft -= game.playTimeMinutes;
        misses = 0;
      } else {
        misses++;
      }
    }
  }

  return SimulationResult(evenings, {
    for (final (i, game) in games.indexed) game.title: counts[i],
  });
}
