import 'dart:convert';
import 'dart:io';

import 'package:board_game_club/board_game_club.dart';
import 'package:shelf/shelf.dart';
import 'package:test/test.dart';

import 'fixtures.dart';

const host = 'http://localhost';

void main() {
  late MemoryGameStore store;
  late List<String> log;
  late List<String> errors;
  late Handler handler;

  Handler build(GameStore store) => buildClubHandler(
    store,
    today: () => today,
    log: log.add,
    logError: errors.add,
  );

  Future<(int, Object?)> send(
    String method,
    String path, [
    Object? body,
  ]) async {
    final response = await handler(
      Request(method, Uri.parse('$host$path'), body: body),
    );
    expect(
      response.headers[HttpHeaders.contentTypeHeader],
      'application/json; charset=utf-8',
    );
    return (response.statusCode, jsonDecode(await response.readAsString()));
  }

  setUp(() {
    store = MemoryGameStore([azul, wings]);
    log = [];
    errors = [];
    handler = build(store);
  });

  test('GET /items повертає всі ігри з замаскованим телефоном', () async {
    final (status, body) = await send('GET', '/items');
    expect(status, HttpStatus.ok);
    expect(body, [publicJson(azul), publicJson(wings)]);
    expect(jsonEncode(body), isNot(contains(azul.ownerPhone)));
  });

  test('GET /items фільтрує за параметрами запиту', () async {
    final (status, body) = await send('GET', '/items?players=5&max-time=90');
    expect(status, HttpStatus.ok);
    expect(body, [publicJson(wings)]);
  });

  test('GET /items з неправильним параметром дає 400', () async {
    final (status, body) = await send('GET', '/items?players=багато');
    expect(status, HttpStatus.badRequest);
    expect(body, containsPair('error', contains('players')));
  });

  test('GET /items/<id> повертає гру з кириличним id', () async {
    final (status, body) = await send('GET', '/items/${azul.id}');
    expect(status, HttpStatus.ok);
    expect(body, containsPair('title', 'Азул'));
  });

  test('GET /items/<id> відсутньої гри дає 404', () async {
    final (status, _) = await send('GET', '/items/невідома-гра');
    expect(status, HttpStatus.notFound);
  });

  test('POST /items створює гру і повертає її адресу', () async {
    final game = Game.fromCsv(azulLine.replaceFirst('Азул', 'Азул 2'));
    final response = await handler(
      Request(
        'POST',
        Uri.parse('$host/items'),
        body: jsonEncode(game.toJson()),
      ),
    );
    expect(response.statusCode, HttpStatus.created);
    expect(await store.load(game.id), game);
    final location = response.headers[HttpHeaders.locationHeader] ?? '';
    final (status, _) = await send('GET', location);
    expect(status, HttpStatus.ok);
  });

  test('POST /items на некоректне тіло дає 400', () async {
    final bodies = [
      '',
      'це не JSON',
      '[]',
      '{"title": "Азул"}',
      jsonEncode({...azul.toJson(), 'title': 'Нова', 'complexity': 9}),
      [0xff, 0xfe],
    ];
    for (final body in bodies) {
      final (status, _) = await send('POST', '/items', body);
      expect(status, HttpStatus.badRequest, reason: '$body');
    }
    expect(await store.loadAll(), hasLength(2));
  });

  test('POST /items наявної гри дає 409', () async {
    final (status, _) = await send('POST', '/items', jsonEncode(azul.toJson()));
    expect(status, HttpStatus.conflict);
  });

  test('невідомий маршрут дає 404 у форматі JSON', () async {
    final (status, _) = await send('GET', '/publishers');
    expect(status, HttpStatus.notFound);
  });

  test('журнал містить метод, шлях і код відповіді', () async {
    await send('GET', '/items/${azul.id}');
    expect(log.single, startsWith('GET /items/${azul.id} → 200'));
  });

  test('збій сховища дає 500 без подробиць для клієнта', () async {
    handler = build(BrokenGameStore());
    final (status, body) = await send('GET', '/items');
    expect(status, HttpStatus.internalServerError);
    expect(jsonEncode(body), isNot(contains('games.json')));
    expect(errors.single, contains('games.json'));
  });
}

class BrokenGameStore() extends MemoryGameStore {
  this : super(const []);

  @override
  Future<List<Game>> loadAll() =>
      throw const FormatException('файл games.json пошкоджено');
}
