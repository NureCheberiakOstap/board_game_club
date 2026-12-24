import 'dart:convert';
import 'dart:io';

import 'package:board_game_club/board_game_club.dart';
import 'package:http/http.dart' as http;

const previewLength = 160;
const baseAddress = 'http://localhost:$defaultPort';
const newGame = {
  'title': 'Патчворк',
  'publisher': 'Lookout Games',
  'minPlayers': 2,
  'maxPlayers': 2,
  'playTimeMinutes': 30,
  'complexity': 1.6,
  'year': 2014,
  'addedOn': '2025-11-02',
  'ownerPhone': '+380671234500',
};

Future<void> main() async {
  final client = http.Client();
  try {
    await get(client, '/items');
    await get(client, '/items?players=5&max-time=90');
    await get(client, '/items?players=багато');
    await get(client, '/items/азул-2017');
    await get(client, '/items/невідома-гра');
    await post(client, jsonEncode(newGame));
    await post(client, jsonEncode(newGame));
    await post(client, jsonEncode({...newGame, 'year': '2014'}));
    await post(client, jsonEncode({...newGame, 'complexity': 9}));
    await post(client, 'це не JSON');
    await get(client, '/publishers');
  } on http.ClientException catch (e) {
    stderr.writeln('Спершу запустіть сервіс: ${e.message}');
    exitCode = exitUnavailable;
  } finally {
    client.close();
  }
}

Future<void> get(http.Client client, String path) async {
  show('GET $path', await client.get(Uri.parse('$baseAddress$path')));
}

Future<void> post(http.Client client, String body) async {
  final uri = Uri.parse('$baseAddress$itemsPath');
  show('POST $itemsPath $body', await client.post(uri, body: body));
}

void show(String request, http.Response response) {
  final body = response.body;
  final preview = body.length > previewLength
      ? '${body.substring(0, previewLength)}…'
      : body;
  print(
    '$request\n  ${response.statusCode} '
    '${response.headers[HttpHeaders.contentTypeHeader]}\n  $preview\n',
  );
}
