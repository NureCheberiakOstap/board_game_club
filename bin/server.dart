import 'dart:io';

import 'package:board_game_club/board_game_club.dart';

Future<void> main(List<String> args) async {
  exitCode = await runServer(args);
}
