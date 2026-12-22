import 'dart:isolate';

import 'package:board_game_club/analytics.dart';
import 'package:board_game_club/async_experiments.dart';
import 'package:board_game_club/async_repository.dart';
import 'package:board_game_club/complexity.dart';
import 'package:board_game_club/contact.dart';
import 'package:board_game_club/copy_events.dart';
import 'package:board_game_club/extensions.dart';
import 'package:board_game_club/game.dart';
import 'package:board_game_club/game_copy.dart';
import 'package:board_game_club/member.dart';
import 'package:board_game_club/repository.dart';
import 'package:board_game_club/simulation.dart';
import 'package:board_game_club/validation.dart';
import 'package:test/test.dart';

const validLine = 'Азул;Plan B Games;2-4;45;1.8;2017;2023-08-19;+380937778899';
const secondLine =
    'Крила;Stonemaier Games;1-5;70;2.4;2019;2024-05-17;+380502223344';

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

  group('CopyStatus', () {
    test('penalty рахує лише прострочені дні', () {
      final due = today.subtract(const Duration(days: 3));
      expect(penalty(Borrowed('M-01', due), today), 3 * dailyPenalty);
      expect(penalty(const Available(), today), 0);
    });

    test('reminder спрацьовує для простроченого примірника', () {
      final copy = GameCopy(
        'C-1',
        Game.fromCsv(validLine),
        const Available(),
      ).lend('M-01', today.subtract(const Duration(days: 1)));
      expect(reminder(copy, today), contains('прострочено'));
    });
  });

  test('Repository знаходить сутність за ідентифікатором', () {
    final repository = Repository<Member>()
      ..add(const Member('M-01', 'Ірина Коваль', '+380671112233'));
    expect(repository.findById('M-01')?.name, 'Ірина Коваль');
    expect(repository.findById('M-02'), isNull);
  });

  test('ContactPhone працює однаково для гри і члена клубу', () {
    const member = Member('M-01', 'Ірина Коваль', '+380671112233');
    expect(member.contactLine, 'M-01: +38067***2233');
    expect(Game.fromCsv(validLine).contactLine, 'азул-2017: +38093***8899');
  });

  test('розширення DateTime і String', () {
    expect(DateTime(2026, 12, 19, 15, 30).dateOnly, DateTime(2026, 12, 19));
    expect(DateTime(2026, 1, 5).formatted, '05.01.2026');
    expect('Брасс. Бірмінгем'.slug, 'брасс-бірмінгем');
  });

  test('ComplexityLevel.of визначає рівень за значенням', () {
    expect(ComplexityLevel.of(1.8), ComplexityLevel.light);
    expect(ComplexityLevel.of(3.9), ComplexityLevel.heavy);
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

  group('AsyncRepository', () {
    late AsyncRepository<Game> repository;
    final azul = Game.fromCsv(validLine);
    final wings = Game.fromCsv(secondLine);

    setUp(() async {
      repository = AsyncRepository<Game>(latency: Duration.zero);
      await repository.saveAll([azul, wings]);
    });

    test('load повертає збережену гру', () async {
      expect(await repository.load(azul.id), azul);
      expect(await repository.loadAll(), [azul, wings]);
    });

    test('load повертає null для відсутнього ідентифікатора', () async {
      expect(await repository.load('невідома-гра'), isNull);
    });

    test('delete видаляє гру і повертає її', () async {
      await expectLater(repository.delete(azul.id), completion(azul));
      expect(repository.length, 1);
    });

    test('delete відсутньої гри завершується StateError', () async {
      await expectLater(repository.delete('невідома-гра'), throwsStateError);
    });

    test('без await збереження ще не відбулося', () async {
      final empty = AsyncRepository<Game>(latency: Duration.zero);
      final saving = empty.save(azul);
      expect(empty.length, 0);
      await saving;
      expect(empty.length, 1);
    });
  });

  group('Група операцій', () {
    late AsyncRepository<Game> repository;
    final azul = Game.fromCsv(validLine);
    final wings = Game.fromCsv(secondLine);
    final ids = [azul.id, 'невідома-гра', wings.id];

    setUp(() async {
      repository = AsyncRepository<Game>(latency: Duration.zero);
      await repository.saveAll([azul, wings]);
    });

    test('одночасне завантаження швидше за послідовне', () async {
      final slow = AsyncRepository<Game>(
        latency: const Duration(milliseconds: 50),
      );
      await slow.saveAll([azul, wings]);
      final timing = await measureLoads(slow, [azul.id, wings.id, azul.id]);
      expect(timing.parallel, lessThan(timing.sequential));
    });

    test('Future.wait повідомляє лише першу помилку', () async {
      expect(
        await loadWithFutureWait(repository, ids),
        'помилка: у сховищі немає невідома-гра',
      );
    });

    test('.wait зберігає значення успішних операцій', () async {
      final result = await loadWithParallelWait(repository, ids);
      expect(result, contains('[0] ${azul.id}: завантажено'));
      expect(result, contains('[1] невідома-гра: помилка'));
      expect(result, contains('[2] ${wings.id}: завантажено'));
    });
  });

  group('Потоки', () {
    final azul = Game.fromCsv(validLine);
    final wings = Game.fromCsv(secondLine);
    late List<GameCopy> copies;

    setUp(() {
      copies = [
        GameCopy('C-1', azul, const Available()),
        GameCopy('C-2', wings, Borrowed('M-01', today)),
        GameCopy('C-3', azul, const InRepair('порвана коробка')),
        GameCopy('C-4', azul, Borrowed('M-02', today)),
      ];
    });

    test('watchAll видає ігри в порядку додавання', () async {
      final repository = AsyncRepository<Game>(latency: Duration.zero);
      await repository.saveAll([azul, wings]);
      await expectLater(
        repository.watchAll(interval: Duration.zero),
        emitsInOrder([azul, wings, emitsDone]),
      );
    });

    test('генератор не запускається до підписки', () async {
      final messages = <String>[];
      final repository = AsyncRepository<Game>(
        latency: Duration.zero,
        log: messages.add,
      );
      final stream = repository.watchAll(interval: Duration.zero);
      await Future<void>.delayed(Duration.zero);
      expect(messages, isEmpty);
      await stream.drain<void>();
      expect(messages, ['watchAll: генератор запущено']);
    });

    test('події, додані до підписки, не губляться', () async {
      final log = CopyEventLog();
      copies.take(3).forEach(log.record);
      final closing = log.close();
      await expectLater(
        log.events.map((e) => e.copyId),
        emitsInOrder(['C-1', 'C-2', 'C-3', emitsDone]),
      );
      await closing;
    });

    test('після помилки потік продовжує видавати події', () async {
      final log = CopyEventLog();
      log
        ..record(copies[0])
        ..fail(StateError('збій'))
        ..record(copies[1]);
      final closing = log.close();
      await expectLater(
        log.events.map((e) => e.copyId),
        emitsInOrder(['C-1', emitsError(isStateError), 'C-2', emitsDone]),
      );
      await closing;
    });

    test('другий слухач одноразового потоку отримує StateError', () async {
      final log = CopyEventLog();
      final subscription = log.events.listen((_) {});
      expect(() => log.events.listen((_) {}), throwsStateError);
      await subscription.cancel();
      await log.close();
    });

    test('конвеєр where/map/take залишає дві перші видачі', () async {
      final log = CopyEventLog();
      copies.forEach(log.record);
      await expectLater(
        lendingFeed(log.events),
        emitsInOrder(['Крила видано (C-2)', 'Азул видано (C-4)', emitsDone]),
      );
      await log.close();
    });
  });

  group('Ізоляти', () {
    final games = [Game.fromCsv(validLine), Game.fromCsv(secondLine)];

    test(
      'Isolate.run дає той самий результат, що й локальний виклик',
      () async {
        final local = simulateEvenings(games, evenings: 1000);
        final isolated = await Isolate.run(
          () => simulateEvenings(games, evenings: 1000),
        );
        expect(isolated.plays, local.plays);
        expect(isolated.totalPlays, greaterThan(0));
      },
    );

    test('зміна глобальної змінної в ізоляті не видна ззовні', () async {
      final before = simulationRuns;
      await Isolate.run(() => simulateEvenings(games, evenings: 1));
      expect(simulationRuns, before);
    });
  });
}
