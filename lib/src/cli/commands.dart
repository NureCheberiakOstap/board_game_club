/// Команди для роботи з колекцією ігор.
library;

import 'dart:io';

import '../analytics/analytics.dart';
import '../analytics/report.dart';
import '../data/game_reader.dart';
import '../model/complexity.dart';
import '../model/game.dart';
import '../model/game_filter.dart';
import '../model/validation.dart';
import 'club_command.dart';

/// Скільки помилок файлу показувати докладно.
const shownErrors = 5;

const _bytesInMegabyte = 1024 * 1024;
const _sortOption = 'sort';
const _descendingFlag = 'desc';

/// Порядок сортування переліку ігор.
enum GameOrder(this.label) {
  /// За назвою.
  title('за назвою'),

  /// За роком випуску.
  year('за роком випуску'),

  /// За тривалістю партії.
  time('за тривалістю партії'),

  /// За складністю.
  complexity('за складністю');

  /// Пояснення порядку для довідки.
  final String label;

  /// Повертає відсортовану копію [games].
  List<Game> sort(List<Game> games, {required bool ascending}) =>
      switch (this) {
        title => sortedBy(games, (g) => g.title, ascending: ascending),
        year => sortedBy<num>(games, (g) => g.year, ascending: ascending),
        time => sortedBy<num>(
          games,
          (g) => g.playTimeMinutes,
          ascending: ascending,
        ),
        complexity => sortedBy<num>(
          games,
          (g) => g.complexity,
          ascending: ascending,
        ),
      };
}

/// Команда `list`: перелік ігор із відбором і сортуванням.
class ListCommand(super.context) extends ClubCommand {
  /// Створює команду та оголошує її опції.
  this {
    argParser
      ..addOption(
        playersParameter,
        abbr: 'p',
        valueHelp: 'N',
        help: 'Лише ігри для N гравців.',
      )
      ..addOption(
        publisherParameter,
        valueHelp: 'назва',
        help: 'Лише ігри цього видавця.',
      )
      ..addOption(
        maxTimeParameter,
        abbr: 't',
        valueHelp: 'хв',
        help: 'Найбільша тривалість партії.',
      )
      ..addOption(
        levelParameter,
        abbr: 'l',
        help: 'Рівень складності.',
        allowed: ComplexityLevel.values.map((level) => level.name),
        allowedHelp: {
          for (final level in ComplexityLevel.values) level.name: level.label,
        },
      )
      ..addOption(
        _sortOption,
        abbr: 's',
        help: 'Порядок сортування.',
        allowed: GameOrder.values.map((order) => order.name),
        allowedHelp: {
          for (final order in GameOrder.values) order.name: order.label,
        },
        defaultsTo: GameOrder.title.name,
      )
      ..addFlag(
        _descendingFlag,
        negatable: false,
        help: 'Сортувати за спаданням.',
      );
  }

  @override
  String get name => 'list';

  @override
  String get description => 'Показати ігри клубу з відбором і сортуванням.';

  @override
  Future<int> run() async {
    final filter = GameFilter.parse({
      for (final name in const [
        playersParameter,
        publisherParameter,
        maxTimeParameter,
        levelParameter,
      ])
        name: ?options.option(name),
    });
    final order = GameOrder.values.byName(
      options.option(_sortOption) ?? GameOrder.title.name,
    );
    final all = await store.loadAll();
    final games = order.sort(
      filter.apply(all),
      ascending: !options.flag(_descendingFlag),
    );
    for (final game in games) {
      context.out.writeln(
        '${game.id} | ${game.title} | ${game.publisher} | '
        '${game.playersLabel} гравців | ${formatDuration(game.playTime)} | '
        '${game.level.label}',
      );
    }
    context.out.writeln('Показано ігор: ${games.length} з ${all.length}');
    return exitOk;
  }
}

/// Команда `add`: додавання однієї гри.
class AddCommand(super.context) extends ClubCommand {
  /// Створює команду.
  this;

  @override
  String get name => 'add';

  @override
  String get description =>
      'Додати гру: "назва;видавець;гравці;хвилини;складність;рік;дата;телефон".';

  @override
  Future<int> run() async {
    final game = Game.fromCsv(singleArgument('рядок гри'));
    final problems = validateGame(game, today: context.today);
    if (problems.isNotEmpty) throw FormatException(problems.join('; '));
    if (!await store.add(game)) {
      context.err.writeln('Гра ${game.id} вже є в колекції.');
      return exitFailure;
    }
    context.out.writeln('Додано ${game.id}');
    return exitOk;
  }
}

/// Команда `import`: завантаження ігор із текстового файлу в сховище.
class ImportCommand(super.context) extends ClubCommand {
  /// Створює команду.
  this;

  @override
  String get name => 'import';

  @override
  String get description => 'Завантажити ігри з файлу CSV у сховище.';

  @override
  Future<int> run() async {
    final path = singleArgument('шлях до файлу');
    final games = <Game>[];
    await for (final (:number, :game, :error) in readGames(
      path,
      today: context.today,
    )) {
      if (game == null) {
        context.err.writeln('рядок $number: $error');
      } else {
        games.add(game);
      }
    }
    await store.saveAll(games);
    context.out.writeln('Завантажено ігор: ${games.length}');
    return exitOk;
  }
}

/// Команда `check`: потокова перевірка файлу без завантаження в пам'ять.
class CheckCommand(super.context) extends ClubCommand {
  /// Створює команду.
  this;

  @override
  String get name => 'check';

  @override
  String get description => 'Перевірити файл CSV, не змінюючи сховища.';

  @override
  Future<int> run() async {
    final path = singleArgument('шлях до файлу');
    final stopwatch = Stopwatch()..start();
    var valid = 0;
    var broken = 0;
    await for (final (:number, :game, :error) in readGames(
      path,
      today: context.today,
    )) {
      if (game != null) {
        valid++;
        continue;
      }
      broken++;
      if (broken <= shownErrors) context.err.writeln('рядок $number: $error');
    }
    context.out
      ..writeln('Коректних рядків: $valid, помилкових: $broken')
      ..writeln('Час: ${stopwatch.elapsedMilliseconds} мс')
      ..writeln(
        "Пам'ять процесу: до ${ProcessInfo.maxRss ~/ _bytesInMegabyte} МБ",
      );
    return broken == 0 ? exitOk : exitDataError;
  }
}

/// Команда `report`: текстовий звіт клубу.
class ReportCommand(super.context) extends ClubCommand {
  /// Створює команду.
  this;

  @override
  String get name => 'report';

  @override
  String get description => 'Показати звіт з найскладнішими іграми.';

  @override
  Future<int> run() async {
    final games = await store.loadAll();
    context.out.write(buildReport(games, today: context.today));
    return exitOk;
  }
}
