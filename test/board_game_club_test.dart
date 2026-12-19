import 'package:board_game_club/analytics.dart';
import 'package:board_game_club/game.dart';
import 'package:board_game_club/report.dart';
import 'package:board_game_club/validation.dart';
import 'package:test/test.dart';

const validLine = 'Азул;Plan B Games;2-4;45;1.8;2017;2023-08-19;+380937778899';

void main() {
  final today = DateTime(2026, 12, 16);

  group('parseLine', () {
    test('розбирає коректний рядок', () {
      final result = parseLine(validLine);
      expect(result.error, isNull);
      expect(result.game?.title, 'Азул');
      expect(result.game?.maxPlayers, 4);
    });

    test('повертає помилку для нечислового поля', () {
      final result = parseLine(validLine.replaceFirst('45', 'сорок'));
      expect(result.game, isNull);
      expect(result.error, contains('тривалість'));
    });

    test('повертає помилку для неповного рядка', () {
      expect(parseLine('Азул;Plan B Games').game, isNull);
    });
  });

  group('Game', () {
    test('fromCsv кидає FormatException для пошкодженого рядка', () {
      expect(() => Game.fromCsv('Азул;Plan B Games'), throwsFormatException);
    });

    test('cached повертає той самий екземпляр', () {
      expect(identical(Game.cached(validLine), Game.cached(validLine)), isTrue);
    });

    test('однакові ігри рівні й мають однаковий hashCode', () {
      final a = Game.fromCsv(validLine);
      final b = Game.fromCsv(validLine);
      expect(identical(a, b), isFalse);
      expect(a, b);
      expect({a, b}, hasLength(1));
    });

    test('гетери обчислюють похідні значення', () {
      final game = Game.fromCsv(validLine);
      expect(game.playersLabel, '2-4');
      expect(game.playTime, const Duration(minutes: 45));
      expect(game.canBePlayedBy(5), isFalse);
    });
  });

  test('parseDate відкидає неіснуючу дату', () {
    expect(parseDate('2024-13-40'), isNull);
    expect(parseDate('2024-02-29'), DateTime(2024, 2, 29));
  });

  test('validateGame знаходить порушення діапазонів', () {
    final game = parseLine(validLine).game;
    expect(game, isNotNull);
    if (game == null) return;
    expect(validateGame(game, today: today), isEmpty);
    expect(validateGame(game, today: DateTime(2016)), isNotEmpty);
  });

  test('maskPhone приховує середні цифри', () {
    expect(maskPhone('+380937778899'), '+38093***8899');
  });

  test('makeCounter зберігає стан між викликами', () {
    final next = makeCounter();
    expect([next(), next(), next()], [1, 2, 3]);
  });
}
