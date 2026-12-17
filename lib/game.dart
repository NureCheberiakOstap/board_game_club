/// Запис про гру клубу та розбір рядка з роздільником.
library;

/// Гра з колекції клубу настільних ігор.
typedef Game = ({
  String title,
  String publisher,
  int minPlayers,
  int maxPlayers,
  int playTimeMinutes,
  double complexity,
  int year,
  DateTime addedOn,
  String ownerPhone,
});

/// Результат розбору одного рядка: гра або опис помилки.
typedef ParseResult = ({Game? game, String? error});

/// Роздільник полів у вхідному рядку.
const fieldSeparator = ';';

/// Кількість полів, яку має містити коректний рядок.
const expectedFieldCount = 8;

/// Формат кількості гравців: мінімум і максимум через дефіс, наприклад `2-4`.
final playersPattern = RegExp(r'^(?<min>\d{1,2})-(?<max>\d{1,2})$');

/// Формат дати `РРРР-ММ-ДД`.
final datePattern = RegExp(r'^(?<year>\d{4})-(?<month>\d{2})-(?<day>\d{2})$');

/// Розбирає рядок [line] у запис [Game].
///
/// Не кидає винятків: якщо рядок пошкоджений, повертає `game: null`
/// і текст помилки в полі `error`.
ParseResult parseLine(String line) {
  final fields = line.split(fieldSeparator).map((f) => f.trim()).toList();
  if (fields.length != expectedFieldCount) {
    return _fail(
      'очікується $expectedFieldCount полів, отримано ${fields.length}',
    );
  }

  final [
    title,
    publisher,
    playersText,
    playTimeText,
    complexityText,
    yearText,
    addedOnText,
    ownerPhone,
  ] = fields;

  if (title.isEmpty || publisher.isEmpty) {
    return _fail('порожня назва або видавець');
  }

  final playersMatch = playersPattern.firstMatch(playersText);
  final minPlayers = int.tryParse(playersMatch?.namedGroup('min') ?? '');
  final maxPlayers = int.tryParse(playersMatch?.namedGroup('max') ?? '');
  if (minPlayers == null || maxPlayers == null) {
    return _fail('кількість гравців "$playersText" не у форматі N-M');
  }

  final playTime = int.tryParse(playTimeText);
  if (playTime == null) {
    return _fail('тривалість "$playTimeText" не є цілим числом');
  }

  final complexity = double.tryParse(complexityText);
  if (complexity == null) {
    return _fail('складність "$complexityText" не є числом');
  }

  final year = int.tryParse(yearText);
  if (year == null) {
    return _fail('рік "$yearText" не є цілим числом');
  }

  final addedOn = parseDate(addedOnText);
  if (addedOn == null) {
    return _fail('дата "$addedOnText" не у форматі РРРР-ММ-ДД');
  }

  return (
    game: (
      title: title,
      publisher: publisher,
      minPlayers: minPlayers,
      maxPlayers: maxPlayers,
      playTimeMinutes: playTime,
      complexity: complexity,
      year: year,
      addedOn: addedOn,
      ownerPhone: ownerPhone,
    ),
    error: null,
  );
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

ParseResult _fail(String message) => (game: null, error: message);
