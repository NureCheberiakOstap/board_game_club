import 'dart:convert';
import 'dart:io';

import 'package:board_game_club/board_game_club.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

import 'fixtures.dart';

void main() {
  group('JSON', () {
    test('toJson і fromJson дають рівну гру', () {
      final decoded = jsonDecode(jsonEncode(azul.toJson()));
      expect(Game.fromJson(decoded as Map<String, dynamic>), azul);
    });

    test('fromJson приймає цілу складність', () {
      final game = Game.fromJson({...azul.toJson(), 'complexity': 2});
      expect(game.complexity, closeTo(2, 1e-9));
    });

    test('fromJson повідомляє назву поля з неправильним типом', () {
      expect(
        () => Game.fromJson({...azul.toJson(), 'year': '2017'}),
        throwsA(
          isA<FormatException>().having(
            (e) => e.message,
            'message',
            contains('"year"'),
          ),
        ),
      );
    });

    test('fromJson відхиляє відсутнє поле й неіснуючу дату', () {
      final withoutTitle = azul.toJson()..remove('title');
      expect(() => Game.fromJson(withoutTitle), throwsFormatException);
      expect(
        () => Game.fromJson({...azul.toJson(), 'addedOn': '2024-13-40'}),
        throwsFormatException,
      );
    });
  });

  group('JsonGameStore', () {
    late Directory directory;
    late String path;
    late JsonGameStore store;

    setUp(() async {
      directory = await Directory.systemTemp.createTemp('club_test');
      path = p.join(directory.path, 'nested', 'games.json');
      store = JsonGameStore(path);
    });

    tearDown(() => directory.delete(recursive: true));

    test('без файлу повертає порожній список', () async {
      expect(await store.loadAll(), isEmpty);
      expect(await store.load(azul.id), isNull);
    });

    test('збережені ігри читає інший екземпляр сховища', () async {
      await store.saveAll([azul, wings]);
      final reopened = JsonGameStore(path);
      expect(await reopened.loadAll(), [azul, wings]);
      expect(await reopened.load(wings.id), wings);
    });

    test('add не замінює наявну гру', () async {
      expect(await store.add(azul), isTrue);
      expect(await store.add(azul), isFalse);
      expect(await store.loadAll(), hasLength(1));
    });

    test('одночасні додавання не губляться', () async {
      await Future.wait([store.add(azul), store.add(wings)]);
      expect(await store.loadAll(), unorderedEquals([azul, wings]));
    });

    test('пошкоджений файл дає FormatException', () async {
      await File(path).create(recursive: true);
      await File(path).writeAsString('{"title": "Азул"}');
      await expectLater(store.loadAll(), throwsFormatException);
    });
  });

  test('readGames видає ігри та помилки з номерами рядків', () async {
    final directory = await Directory.systemTemp.createTemp('club_test');
    addTearDown(() => directory.delete(recursive: true));
    final file = File(p.join(directory.path, 'games.csv'));
    await file.writeAsString('$azulLine\n\nАзул;Plan B Games\n$wingsLine\n');

    final lines = await readGames(file.path, today: today).toList();

    expect(lines.map((line) => line.number), [1, 3, 4]);
    expect(lines.map((line) => line.game), [azul, null, wings]);
    expect(lines[1].error, contains('очікується 8 полів'));
  });
}
