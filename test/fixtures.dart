import 'package:board_game_club/board_game_club.dart';

const azulLine = 'Азул;Plan B Games;2-4;45;1.8;2017;2023-08-19;+380937778899';
const wingsLine =
    'Крила;Stonemaier Games;1-5;70;2.4;2019;2024-05-17;+380502223344';

final azul = Game.fromCsv(azulLine);
final wings = Game.fromCsv(wingsLine);
final today = DateTime(2026, 12, 23);
