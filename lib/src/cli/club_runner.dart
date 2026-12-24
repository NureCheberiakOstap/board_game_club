/// Запуск команд застосунку й перетворення помилок на коди завершення.
library;

import 'dart:io';

import 'package:args/command_runner.dart';
import 'package:http/http.dart' as http;

import '../data/json_game_store.dart';
import '../model/extensions.dart';
import 'club_command.dart';
import 'commands.dart';
import 'info_command.dart';

/// Назва виконуваного файлу в довідці.
const executableName = 'board_game_club';

/// Розбирає аргументи [args], виконує команду й повертає код завершення.
///
/// Результати йдуть у [out], помилки — в [err]; за замовчуванням це
/// `stdout` і `stderr`. Параметри потрібні тестам, щоб перехопити вивід і підмінити
/// мережу через [newClient].
Future<int> runClub(
  List<String> args, {
  StringSink? out,
  StringSink? err,
  DateTime? today,
  http.Client Function() newClient = http.Client.new,
}) async {
  final context = CliContext(
    out: out ?? stdout,
    err: err ?? stderr,
    today: today ?? DateTime.now().dateOnly,
    newClient: newClient,
  );
  try {
    return await _ClubRunner(context).run(args) ?? exitOk;
  } on UsageException catch (e) {
    context.err.writeln(e);
    return exitUsage;
  } on FormatException catch (e) {
    context.err.writeln('Помилка даних: ${e.message}');
    return exitDataError;
  } on FileSystemException catch (e) {
    context.err.writeln('Помилка файлу ${e.path}: ${e.message}');
    return exitFileError;
  }
}

class _ClubRunner(this._context) extends CommandRunner<int> {
  this : super(executableName, 'Облік ігор клубу настільних ігор.') {
    argParser.addOption(
      dataOption,
      abbr: 'd',
      valueHelp: 'шлях',
      help: 'Файл даних у форматі JSON.',
      defaultsTo: defaultDataPath,
    );
    addCommand(ListCommand(_context));
    addCommand(AddCommand(_context));
    addCommand(ImportCommand(_context));
    addCommand(CheckCommand(_context));
    addCommand(ReportCommand(_context));
    addCommand(InfoCommand(_context));
  }

  final CliContext _context;

  @override
  void printUsage() => _context.out.writeln(usage);
}
