/// Спільна основа команд застосунку.
library;

import 'package:args/args.dart';
import 'package:args/command_runner.dart';
import 'package:http/http.dart' as http;

import '../data/game_store.dart';
import '../data/json_game_store.dart';

/// Код успішного завершення.
const exitOk = 0;

/// Код завершення, коли гри не знайдено або її не можна додати.
const exitFailure = 1;

/// Код завершення для неправильних аргументів командного рядка.
const exitUsage = 64;

/// Код завершення для пошкоджених вхідних даних.
const exitDataError = 65;

/// Код завершення, коли файл неможливо прочитати чи записати.
const exitFileError = 66;

/// Код завершення, коли зовнішній сервіс недоступний.
const exitUnavailable = 69;

/// Назва опції зі шляхом до файлу даних.
const dataOption = 'data';

/// Оточення, з яким працюють команди: потоки виведення, дата й мережа.
class const CliContext({
  /// Куди писати результати.
  required final StringSink out,

  /// Куди писати повідомлення про помилки.
  required final StringSink err,

  /// Поточна дата без часу.
  required final DateTime today,

  /// Створює клієнт HTTP; той, хто його отримав, мусить його закрити.
  required final http.Client Function() newClient,
}) {
  /// Створює оточення команд.
  this;
}

/// Команда застосунку, яка повертає код завершення процесу.
abstract class ClubCommand(
  /// Оточення команди.
  final CliContext context,
) extends Command<int> {
  /// Створює команду для оточення [context].
  this;

  /// Розібрані опції й аргументи цієї команди.
  ArgResults get options =>
      argResults ?? (throw StateError('команду "$name" ще не запущено'));

  /// Сховище у файлі, заданому глобальною опцією `--data`.
  GameStore get store =>
      JsonGameStore(globalResults?.option(dataOption) ?? defaultDataPath);

  /// Єдиний позиційний аргумент команди з назвою [title].
  ///
  /// Завершує команду помилкою використання, якщо аргументів не один.
  String singleArgument(String title) => switch (options.rest) {
    [final argument] => argument,
    _ => usageException('Очікується один аргумент: $title.'),
  };

  @override
  void printUsage() => context.out.writeln(usage);
}
