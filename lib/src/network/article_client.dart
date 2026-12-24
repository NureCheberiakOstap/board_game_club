/// Клієнт REST API Вікіпедії.
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import 'article_exception.dart';
import 'game_article.dart';

/// Вузол зовнішнього REST API; ключ автентифікації не потрібен.
const articleHost = 'en.wikipedia.org';

/// Скільки чекати на відповідь сервісу.
const requestTimeout = Duration(seconds: 10);

const _summaryPath = ['api', 'rest_v1', 'page', 'summary'];
const _headers = {
  HttpHeaders.acceptHeader: 'application/json',
  HttpHeaders.userAgentHeader: 'student-dart-app/1.0 (package:http)',
};
const _firstErrorStatus = 300;

/// Отримує довідки про ігри через переданий [http.Client].
///
/// Клієнт створює і закриває той, хто викликає: одне з'єднання
/// використовується для кількох запитів, а в тестах замість мережі
/// передається `MockClient`.
class const ArticleClient(final http.Client _client) {
  /// Створює клієнт поверх готового [http.Client].
  this;

  /// Повертає довідку зі статті [title].
  ///
  /// Кидає [ConnectionFailure], [StatusFailure] або [BodyFailure].
  Future<GameArticle> fetch(String title) async {
    final uri = Uri(
      scheme: 'https',
      host: articleHost,
      pathSegments: [..._summaryPath, title.replaceAll(' ', '_')],
    );
    final response = await _get(uri);
    if (response.statusCode < HttpStatus.ok ||
        response.statusCode >= _firstErrorStatus) {
      throw StatusFailure(
        response.statusCode,
        _explain(response.statusCode, title),
      );
    }
    try {
      final decoded = jsonDecode(utf8.decode(response.bodyBytes));
      if (decoded is! Map<String, dynamic>) {
        throw const FormatException("очікується об'єкт JSON");
      }
      return GameArticle.fromJson(decoded);
    } on FormatException catch (e) {
      throw BodyFailure('некоректна відповідь на "$title": ${e.message}');
    }
  }

  Future<http.Response> _get(Uri uri) async {
    try {
      return await _client.get(uri, headers: _headers).timeout(requestTimeout);
    } on SocketException catch (e) {
      throw ConnectionFailure("немає з'єднання з $articleHost: ${e.message}");
    } on http.ClientException catch (e) {
      throw ConnectionFailure('запит перервано: ${e.message}');
    } on TlsException catch (e) {
      throw ConnectionFailure(
        "захищене з'єднання не встановлено: ${e.message}",
      );
    } on TimeoutException {
      throw ConnectionFailure(
        '$articleHost не відповів за ${requestTimeout.inSeconds} с',
      );
    }
  }
}

String _explain(int statusCode, String title) => switch (statusCode) {
  HttpStatus.notFound => 'статті "$title" немає',
  HttpStatus.tooManyRequests => 'забагато запитів, спробуйте за хвилину',
  _ => 'сервіс не виконав запит "$title"',
};
