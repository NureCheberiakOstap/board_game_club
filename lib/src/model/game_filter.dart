/// Відбір ігор за умовами, спільний для консолі та HTTP-сервісу.
library;

import 'complexity.dart';
import 'game.dart';

/// Назва параметра з кількістю гравців.
const playersParameter = 'players';

/// Назва параметра з видавцем.
const publisherParameter = 'publisher';

/// Назва параметра з найбільшою тривалістю партії у хвилинах.
const maxTimeParameter = 'max-time';

/// Назва параметра з рівнем складності.
const levelParameter = 'level';

/// Умови відбору ігор; умова зі значенням `null` не застосовується.
class const GameFilter({
  /// Кількість гравців, для якої має підходити гра.
  final int? players,

  /// Видавець гри; регістр не враховується.
  final String? publisher,

  /// Найбільша тривалість партії у хвилинах.
  final int? maxTime,

  /// Рівень складності.
  final ComplexityLevel? level,
}) {
  /// Створює фільтр із заданими умовами.
  this;

  /// Створює фільтр із текстових параметрів [parameters].
  ///
  /// Невідомі назви не враховуються. Кидає [FormatException], якщо число
  /// чи рівень складності записано неправильно.
  GameFilter.parse(Map<String, String> parameters)
    : this(
        players: _parsePositive(parameters, playersParameter),
        publisher: parameters[publisherParameter],
        maxTime: _parsePositive(parameters, maxTimeParameter),
        level: _parseLevel(parameters[levelParameter]),
      );

  /// Чи задовольняє гра [game] усі задані умови.
  bool matches(Game game) {
    final GameFilter(:players, :publisher, :maxTime, :level) = this;
    return (players == null || game.canBePlayedBy(players)) &&
        (publisher == null ||
            game.publisher.toLowerCase() == publisher.toLowerCase()) &&
        (maxTime == null || game.playTimeMinutes <= maxTime) &&
        (level == null || game.level == level);
  }

  /// Повертає ігри з [games], що задовольняють фільтр.
  List<Game> apply(Iterable<Game> games) => games.where(matches).toList();
}

int? _parsePositive(Map<String, String> parameters, String name) {
  final text = parameters[name];
  if (text == null) return null;
  final value = int.tryParse(text);
  if (value == null || value < 1) {
    throw FormatException('$name "$text" не є додатним цілим числом');
  }
  return value;
}

ComplexityLevel? _parseLevel(String? text) {
  if (text == null) return null;
  final level = ComplexityLevel.values.asNameMap()[text];
  if (level == null) {
    final allowed = ComplexityLevel.values.map((l) => l.name).join(', ');
    throw FormatException('$levelParameter "$text" не є одним із: $allowed');
  }
  return level;
}
