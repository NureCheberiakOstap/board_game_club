/// Маршрути HTTP-сервісу клубу.
library;

import 'dart:convert';
import 'dart:io';

import 'package:shelf/shelf.dart';
import 'package:shelf_router/shelf_router.dart';

import '../data/game_store.dart';
import '../model/game.dart';
import '../model/game_filter.dart';
import '../model/validation.dart';

/// Шлях колекції ігор.
const itemsPath = '/items';

const _jsonHeaders = {
  HttpHeaders.contentTypeHeader: 'application/json; charset=utf-8',
};

/// Будує маршрути над сховищем [store].
///
/// - `GET /items` — перелік ігор з фільтрами `players`, `publisher`,
///   `max-time`, `level`;
/// - `GET /items/<id>` — одна гра або 404;
/// - `POST /items` — нова гра: 201, 400 на некоректне тіло, 409, якщо
///   така гра вже є.
///
/// Функція [today] повертає дату, на яку перевіряють нову гру.
Handler buildGameRouter(GameStore store, {required DateTime Function() today}) {
  final router = Router(
    notFoundHandler: (_) => jsonError(HttpStatus.notFound, 'немає маршруту'),
  );

  router.get(itemsPath, (Request request) async {
    final GameFilter filter;
    try {
      filter = GameFilter.parse(request.url.queryParameters);
    } on FormatException catch (e) {
      return jsonError(HttpStatus.badRequest, e.message);
    }
    final games = filter.apply(await store.loadAll());
    return jsonResponse(HttpStatus.ok, games.map(publicJson).toList());
  });

  router.get('$itemsPath/<id>', (Request request, String id) async {
    final game = await store.load(Uri.decodeComponent(id));
    return game == null
        ? jsonError(HttpStatus.notFound, 'гри не знайдено')
        : jsonResponse(HttpStatus.ok, publicJson(game));
  });

  router.post(itemsPath, (Request request) async {
    final Game game;
    try {
      game = _parseGame(await request.readAsString());
    } on FormatException catch (e) {
      return jsonError(HttpStatus.badRequest, e.message);
    }
    final problems = validateGame(game, today: today());
    if (problems.isNotEmpty) {
      return jsonError(HttpStatus.badRequest, problems.join('; '));
    }
    if (!await store.add(game)) {
      return jsonError(HttpStatus.conflict, 'гра ${game.id} вже є');
    }
    return jsonResponse(
      HttpStatus.created,
      publicJson(game),
      headers: {
        HttpHeaders.locationHeader:
            '$itemsPath/${Uri.encodeComponent(game.id)}',
      },
    );
  });

  return router.call;
}

/// Подає гру для відповіді сервісу: з ідентифікатором і замаскованим
/// телефоном власника.
Map<String, Object?> publicJson(Game game) => {
  'id': game.id,
  ...game.toJson(),
  'ownerPhone': game.maskedPhone,
};

/// Створює відповідь JSON у кодуванні UTF-8 з кодом [status].
Response jsonResponse(
  int status,
  Object? body, {
  Map<String, String> headers = const {},
}) => Response(
  status,
  body: jsonEncode(body),
  headers: {..._jsonHeaders, ...headers},
);

/// Створює відповідь про помилку з поясненням [message].
Response jsonError(int status, String message) =>
    jsonResponse(status, {'error': message});

Game _parseGame(String body) {
  final Object? decoded;
  try {
    decoded = jsonDecode(body);
  } on FormatException {
    throw const FormatException('тіло запиту не є коректним JSON');
  }
  return switch (decoded) {
    final Map<String, dynamic> json => Game.fromJson(json),
    _ => throw const FormatException("очікується об'єкт JSON"),
  };
}
