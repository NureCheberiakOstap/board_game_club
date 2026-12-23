/// Клас гри клубу та розбір рядка з роздільником.
library;

import 'complexity.dart';
import 'contact.dart';
import 'extensions.dart';
import 'repository.dart';

/// Роздільник полів у вхідному рядку.
const fieldSeparator = ';';

/// Кількість полів, яку має містити коректний рядок.
const expectedFieldCount = 8;

/// Формат кількості гравців: мінімум і максимум через дефіс, наприклад `2-4`.
final playersPattern = RegExp(r'^(?<min>\d{1,2})-(?<max>\d{1,2})$');

/// Формат дати `РРРР-ММ-ДД`.
final datePattern = RegExp(r'^(?<year>\d{4})-(?<month>\d{2})-(?<day>\d{2})$');

/// Незмінна гра з колекції клубу настільних ігор.
///
/// Поля оголошено прямо в первинному конструкторі: `final` перед
/// параметром робить його полем класу.
class const Game({
  /// Назва гри.
  required final String title,

  /// Видавець гри.
  required final String publisher,

  /// Найменша кількість гравців.
  required final int minPlayers,

  /// Найбільша кількість гравців.
  required final int maxPlayers,

  /// Тривалість однієї партії у хвилинах.
  required final int playTimeMinutes,

  /// Складність за шкалою 1.0–5.0.
  required final double complexity,

  /// Рік випуску.
  required final int year,

  /// Дата додавання гри до клубу.
  required final DateTime addedOn,

  /// Телефон члена клубу, який приніс гру.
  required final String ownerPhone,
}) extends Identifiable with ContactPhone {
  /// Створює гру з уже перевірених значень.
  this;

  /// Розбирає рядок [line] формату
  /// `назва;видавець;гравці;хвилини;складність;рік;дата;телефон`.
  ///
  /// Кидає [FormatException], якщо рядок пошкоджений.
  Game.fromCsv(String line) : this._fromFields(_splitFields(line));

  /// Створює гру з об'єкта JSON [json], отриманого від `jsonDecode`.
  ///
  /// Кидає [FormatException], якщо поле відсутнє, має інший тип або
  /// значення не розбирається.
  Game.fromJson(Map<String, dynamic> json)
    : this(
        title: _requireText(_field<String>(json, 'title'), 'назва'),
        publisher: _requireText(_field<String>(json, 'publisher'), 'видавець'),
        minPlayers: _field<int>(json, 'minPlayers'),
        maxPlayers: _field<int>(json, 'maxPlayers'),
        playTimeMinutes: _field<int>(json, 'playTimeMinutes'),
        complexity: _field<num>(json, 'complexity').toDouble(),
        year: _field<int>(json, 'year'),
        addedOn: _requireDate(_field<String>(json, 'addedOn')),
        ownerPhone: _field<String>(json, 'ownerPhone'),
      );

  Game._fromFields(List<String> fields)
    : this(
        title: _requireText(fields[0], 'назва'),
        publisher: _requireText(fields[1], 'видавець'),
        minPlayers: _parsePlayers(fields[2], 'min'),
        maxPlayers: _parsePlayers(fields[2], 'max'),
        playTimeMinutes: _parseInt(fields[3], 'тривалість'),
        complexity: _parseDouble(fields[4], 'складність'),
        year: _parseInt(fields[5], 'рік'),
        addedOn: _requireDate(fields[6]),
        ownerPhone: fields[7],
      );

  /// Повертає раніше розібраний екземпляр для того самого рядка [line].
  ///
  /// Повторний розбір не виконується: однакові рядки дають один об'єкт.
  factory Game.cached(String line) =>
      _cache.putIfAbsent(line.trim(), () => Game.fromCsv(line));

  static final _cache = <String, Game>{};

  /// Ідентифікатор гри: назва у вигляді slug і рік, наприклад `азул-2017`.
  @override
  String get id => '${title.slug}-$year';

  /// Телефон власника гри; потрібен домішці [ContactPhone].
  @override
  String get phone => ownerPhone;

  /// Кількість гравців у вигляді `2-4` або `2`, якщо межі збігаються.
  String get playersLabel =>
      minPlayers == maxPlayers ? '$minPlayers' : '$minPlayers-$maxPlayers';

  /// Тривалість однієї партії.
  Duration get playTime => Duration(minutes: playTimeMinutes);

  /// Рівень складності гри.
  ComplexityLevel get level => ComplexityLevel.of(complexity);

  /// Чи можна грати самому.
  bool get supportsSolo => minPlayers == 1;

  /// Чи підходить гра компанії з [players] осіб.
  bool canBePlayedBy(int players) =>
      minPlayers <= players && players <= maxPlayers;

  /// Подає гру як об'єкт JSON; [Game.fromJson] відновлює з нього рівну гру.
  Map<String, Object?> toJson() => {
    'title': title,
    'publisher': publisher,
    'minPlayers': minPlayers,
    'maxPlayers': maxPlayers,
    'playTimeMinutes': playTimeMinutes,
    'complexity': complexity,
    'year': year,
    'addedOn': addedOn.isoDate,
    'ownerPhone': ownerPhone,
  };

  @override
  bool operator ==(Object other) =>
      other is Game &&
      other.title == title &&
      other.publisher == publisher &&
      other.minPlayers == minPlayers &&
      other.maxPlayers == maxPlayers &&
      other.playTimeMinutes == playTimeMinutes &&
      other.complexity == complexity &&
      other.year == year &&
      other.addedOn == addedOn &&
      other.ownerPhone == ownerPhone;

  @override
  int get hashCode => Object.hash(
    title,
    publisher,
    minPlayers,
    maxPlayers,
    playTimeMinutes,
    complexity,
    year,
    addedOn,
    ownerPhone,
  );

  @override
  String toString() =>
      'Game($title, $publisher, $year, $playersLabel гравців, '
      '$playTimeMinutes хв, складність $complexity)';
}

/// Результат розбору одного рядка: гра або опис помилки.
typedef ParseResult = ({Game? game, String? error});

/// Розбирає рядок [line] у [Game], не кидаючи винятків.
///
/// Якщо рядок пошкоджений, повертає `game: null` і текст помилки.
ParseResult parseLine(String line) {
  try {
    return (game: Game.fromCsv(line), error: null);
  } on FormatException catch (e) {
    return (game: null, error: e.message);
  }
}

/// Розбирає всі рядки [lines] і розділяє їх на ігри та помилки.
///
/// Кожна помилка містить номер рядка, починаючи з одиниці.
({List<Game> games, List<String> errors}) parseAll(List<String> lines) {
  final results = lines.map(parseLine).toList();

  final games = results.map((r) => r.game).nonNulls.toList();
  final errors = results.indexed
      .where((entry) => entry.$2.error != null)
      .map((entry) => 'рядок ${entry.$1 + 1}: ${entry.$2.error}')
      .toList();

  return (games: games, errors: errors);
}

/// Розбирає дату [text] у форматі `РРРР-ММ-ДД` без «перенесення» значень.
///
/// `DateTime.tryParse('2024-13-40')` поверне 9 лютого 2025 року, тому
/// після розбору місяць і день звіряються з тими, що були в рядку.
DateTime? parseDate(String text) {
  final match = datePattern.firstMatch(text);
  final date = DateTime.tryParse(text);
  if (match == null || date == null) return null;

  final month = int.tryParse(match.namedGroup('month') ?? '');
  final day = int.tryParse(match.namedGroup('day') ?? '');
  return date.month == month && date.day == day ? date : null;
}

T _field<T>(Map<String, dynamic> json, String name) {
  try {
    return json[name] as T;
  } on TypeError {
    throw FormatException(
      'поле "$name" має бути типу $T, отримано ${json[name].runtimeType}',
    );
  }
}

List<String> _splitFields(String line) {
  final fields = line.split(fieldSeparator).map((f) => f.trim()).toList();
  if (fields.length != expectedFieldCount) {
    throw FormatException(
      'очікується $expectedFieldCount полів, отримано ${fields.length}',
    );
  }
  return fields;
}

String _requireText(String text, String name) =>
    text.isEmpty ? throw FormatException('порожнє поле "$name"') : text;

int _parsePlayers(String text, String group) =>
    int.tryParse(playersPattern.firstMatch(text)?.namedGroup(group) ?? '') ??
    (throw FormatException('кількість гравців "$text" не у форматі N-M'));

int _parseInt(String text, String name) =>
    int.tryParse(text) ??
    (throw FormatException('$name "$text" не є цілим числом'));

double _parseDouble(String text, String name) =>
    double.tryParse(text) ??
    (throw FormatException('$name "$text" не є числом'));

DateTime _requireDate(String text) =>
    parseDate(text) ??
    (throw FormatException('дата "$text" не у форматі РРРР-ММ-ДД'));
