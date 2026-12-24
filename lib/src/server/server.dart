/// Запуск HTTP-сервісу з командного рядка.
library;

import 'dart:io';

import 'package:args/args.dart';
import 'package:shelf/shelf_io.dart' as io;

import '../cli/club_command.dart';
import '../data/json_game_store.dart';
import '../model/extensions.dart';
import 'middleware.dart';

/// Порт сервісу за замовчуванням.
const defaultPort = 8080;

const _portOption = 'port';
const _helpFlag = 'help';

/// Запускає сервіс з аргументами [args] і повертає код завершення.
///
/// Сервіс слухає лише локальну адресу. Код [exitOk] означає, що сервер
/// запущено: процес працює, доки його не зупинять (Ctrl+C).
Future<int> runServer(List<String> args) async {
  final parser = ArgParser()
    ..addOption(
      _portOption,
      abbr: 'p',
      help: 'Порт сервісу.',
      defaultsTo: '$defaultPort',
    )
    ..addOption(
      dataOption,
      abbr: 'd',
      help: 'Файл даних у форматі JSON.',
      defaultsTo: defaultDataPath,
    )
    ..addFlag(_helpFlag, abbr: 'h', negatable: false, help: 'Довідка.');
  try {
    final options = parser.parse(args);
    if (options.flag(_helpFlag)) {
      stdout.writeln('HTTP-сервіс клубу настільних ігор.\n\n${parser.usage}');
      return exitOk;
    }
    final portText = options.option(_portOption) ?? '$defaultPort';
    final port =
        int.tryParse(portText) ??
        (throw FormatException('порт "$portText" не є числом'));
    final handler = buildClubHandler(
      JsonGameStore(options.option(dataOption) ?? defaultDataPath),
      today: () => DateTime.now().dateOnly,
      log: stdout.writeln,
      logError: stderr.writeln,
    );
    final server = await io.serve(handler, InternetAddress.loopbackIPv4, port);
    stdout.writeln('Сервіс: http://localhost:${server.port}/items');
    return exitOk;
  } on FormatException catch (e) {
    stderr.writeln('${e.message}\n\n${parser.usage}');
    return exitUsage;
  } on SocketException catch (e) {
    stderr.writeln('Не вдалося зайняти порт: ${e.message}');
    return exitUnavailable;
  }
}
