/// Перевірка діапазонів значень у записах про ігри.
library;

import 'game.dart';

/// Найраніший рік випуску, який вважається правдоподібним.
const minYear = 1900;

/// Найбільша допустима кількість гравців.
const maxPlayersLimit = 20;

/// Найкоротша допустима тривалість партії у хвилинах.
const minPlayTime = 5;

/// Найдовша допустима тривалість партії у хвилинах.
const maxPlayTime = 600;

/// Нижня межа шкали складності.
const minComplexity = 1.0;

/// Верхня межа шкали складності.
const maxComplexity = 5.0;

/// Формат українського мобільного номера: код оператора і сім цифр.
final phonePattern = RegExp(r'^\+380(?<operator>\d{2})(?<number>\d{7})$');

/// Перевіряє гру [game] і повертає перелік порушень.
///
/// Порожній список означає, що запис коректний. Дата [today] передається
/// ззовні, щоб результат не залежав від моменту запуску.
List<String> validateGame(Game game, {required DateTime today}) {
  return [
    if (game.year < minYear || game.year > today.year)
      'рік ${game.year} поза межами $minYear–${today.year}',
    if (game.minPlayers < 1 || game.maxPlayers > maxPlayersLimit)
      'кількість гравців поза межами 1–$maxPlayersLimit',
    if (game.minPlayers > game.maxPlayers)
      'мінімум гравців більший за максимум',
    if (game.playTimeMinutes < minPlayTime ||
        game.playTimeMinutes > maxPlayTime)
      'тривалість ${game.playTimeMinutes} хв поза межами '
          '$minPlayTime–$maxPlayTime',
    if (game.complexity < minComplexity || game.complexity > maxComplexity)
      'складність ${game.complexity} поза межами '
          '$minComplexity–$maxComplexity',
    if (game.addedOn.isAfter(today)) 'дата додавання в майбутньому',
    if (game.addedOn.year < game.year) 'гру додано раніше, ніж її випущено',
    if (!phonePattern.hasMatch(game.ownerPhone))
      'телефон "${game.ownerPhone}" не у форматі +380XXXXXXXXX',
  ];
}

/// Повертає лише ті ігри з [games], що пройшли перевірку на дату [today].
List<Game> onlyValid(List<Game> games, {required DateTime today}) =>
    games.where((g) => validateGame(g, today: today).isEmpty).toList();
