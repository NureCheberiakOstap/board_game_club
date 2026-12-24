import 'dart:convert';
import 'dart:io';

import 'package:board_game_club/board_game_club.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

import 'fixtures.dart';

const articleJson = {
  'title': 'Azul (board game)',
  'description': 'Board game',
  'extract': 'Azul is an abstract strategy board game.',
  'content_urls': {
    'desktop': {'page': 'https://en.wikipedia.org/wiki/Azul_(board_game)'},
  },
};

MockClient respond(String body, {int status = HttpStatus.ok}) =>
    MockClient((_) async => http.Response(body, status));

void main() {
  group('ArticleClient', () {
    test('перетворює відповідь на GameArticle', () async {
      final requested = <Uri>[];
      final client = MockClient((request) async {
        requested.add(request.url);
        return http.Response(jsonEncode(articleJson), HttpStatus.ok);
      });
      final article = await ArticleClient(client).fetch('Azul (board game)');
      expect(article.title, 'Azul (board game)');
      expect(article.url.host, articleHost);
      expect(requested.single.pathSegments.last, 'Azul_(board_game)');
    });

    test("немає з'єднання: ConnectionFailure", () {
      final client = MockClient(
        (_) => throw const SocketException('Failed host lookup'),
      );
      expect(
        ArticleClient(client).fetch('Azul'),
        throwsA(isA<ConnectionFailure>()),
      );
    });

    test('код 404: StatusFailure', () {
      expect(
        ArticleClient(respond('{}', status: HttpStatus.notFound)).fetch('Azul'),
        throwsA(
          isA<StatusFailure>().having(
            (e) => e.statusCode,
            'statusCode',
            HttpStatus.notFound,
          ),
        ),
      );
    });

    test('некоректне тіло: BodyFailure', () {
      for (final body in ['<html>', '[]', '{"title": "Azul"}']) {
        expect(
          ArticleClient(respond(body)).fetch('Azul'),
          throwsA(isA<BodyFailure>()),
          reason: body,
        );
      }
    });
  });

  group('Команда info', () {
    late Directory directory;
    late String data;
    late StringBuffer out;
    late StringBuffer err;

    setUp(() async {
      directory = await Directory.systemTemp.createTemp('club_test');
      data = p.join(directory.path, 'games.json');
      out = StringBuffer();
      err = StringBuffer();
      await JsonGameStore(data).saveAll([azul]);
    });

    tearDown(() => directory.delete(recursive: true));

    Future<int> info(String id, http.Client client) => runClub(
      ['-d', data, 'info', id],
      out: out,
      err: err,
      today: today,
      newClient: () => client,
    );

    test('показує довідку про гру', () async {
      expect(await info(azul.id, respond(jsonEncode(articleJson))), exitOk);
      expect(out.toString(), contains('abstract strategy'));
    });

    test('відмова сервісу дає код 69 і повідомлення в err', () async {
      final client = respond('', status: HttpStatus.internalServerError);
      expect(await info(azul.id, client), exitUnavailable);
      expect(err.toString(), contains('HTTP 500'));
      expect(out.isEmpty, isTrue);
    });

    test('невідома гра дає код 1 без запиту до мережі', () async {
      final client = MockClient((_) => fail('запиту не мало бути'));
      expect(await info('невідома-гра', client), exitFailure);
    });
  });
}
