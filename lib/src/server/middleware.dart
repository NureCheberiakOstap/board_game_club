/// Проміжні обробники HTTP-сервісу.
library;

import 'dart:io';

import 'package:shelf/shelf.dart';

import '../data/game_store.dart';
import 'game_router.dart';

/// Записує в [log] метод, шлях, код відповіді й тривалість кожного запиту.
Middleware requestLogger(void Function(String line) log) =>
    (inner) => (request) async {
      final stopwatch = Stopwatch()..start();
      final response = await inner(request);
      final target = Uri.decodeFull('${request.url}');
      log(
        '${request.method} /$target → ${response.statusCode} '
        '(${stopwatch.elapsedMilliseconds} мс)',
      );
      return response;
    };

/// Перетворює збій сховища на відповідь 500 у форматі JSON.
///
/// Подробиці записуються в [logError], а клієнт отримує лише загальне
/// повідомлення.
Middleware storageErrors(void Function(String line) logError) =>
    (inner) => (request) async {
      try {
        return await inner(request);
      } on FormatException catch (e) {
        logError('Дані пошкоджено: ${e.message}');
      } on FileSystemException catch (e) {
        logError('Помилка файлу ${e.path}: ${e.message}');
      }
      return jsonError(
        HttpStatus.internalServerError,
        'сховище даних недоступне',
      );
    };

/// Збирає повний обробник сервісу: журнал, обробка збоїв і маршрути.
Handler buildClubHandler(
  GameStore store, {
  required DateTime Function() today,
  required void Function(String line) log,
  required void Function(String line) logError,
}) => const Pipeline()
    .addMiddleware(requestLogger(log))
    .addMiddleware(storageErrors(logError))
    .addHandler(buildGameRouter(store, today: today));
