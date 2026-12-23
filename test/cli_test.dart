import 'dart:io';

import 'package:board_game_club/board_game_club.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

import 'fixtures.dart';

void main() {
  late Directory directory;
  late String data;
  late StringBuffer out;
  late StringBuffer err;

  Future<int> run(List<String> args) =>
      runClub(['--data', data, ...args], out: out, err: err, today: today);

  setUp(() async {
    directory = await Directory.systemTemp.createTemp('club_test');
    data = p.join(directory.path, 'games.json');
    out = StringBuffer();
    err = StringBuffer();
    await JsonGameStore(data).saveAll([azul, wings]);
  });

  tearDown(() => directory.delete(recursive: true));

  test('--help показує довідку з командами', () async {
    expect(await run(['--help']), exitOk);
    expect(out.toString(), allOf(contains('list'), contains('import')));
  });

  test('невідома команда й опція дають код 64', () async {
    expect(await run(['невідома']), exitUsage);
    expect(await run(['list', '--sort', 'price']), exitUsage);
    expect(out.isEmpty, isTrue);
    expect(err.toString(), contains('невідома'));
  });

  test('list відбирає за кількістю гравців', () async {
    expect(await run(['list', '--players', '5']), exitOk);
    expect(out.toString(), contains(wings.id));
    expect(out.toString(), isNot(contains(azul.id)));
  });

  test('list сортує за спаданням тривалості', () async {
    await run(['list', '-s', 'time', '--desc']);
    final text = out.toString();
    expect(text.indexOf(wings.id), lessThan(text.indexOf(azul.id)));
  });

  test('list з нечисловою кількістю гравців дає код 65', () async {
    expect(await run(['list', '-p', 'двоє']), exitDataError);
    expect(err.toString(), contains('players "двоє"'));
  });

  test('add додає гру один раз', () async {
    const line =
        'Каркасон;Hans im Glück;2-5;45;1.9;2000;2023-02-14;'
        '+380671234567';
    expect(await run(['add', line]), exitOk);
    expect(await run(['add', line]), exitFailure);
    expect(await JsonGameStore(data).loadAll(), hasLength(3));
  });

  test('add без аргументу дає код 64', () async {
    expect(await run(['add']), exitUsage);
  });

  test('import повідомляє помилки в err і зберігає решту', () async {
    final file = File(p.join(directory.path, 'games.csv'));
    await file.writeAsString(
      '${azulLine.replaceFirst('Азул', 'Азул 2')}\nпошкоджений рядок\n',
    );
    expect(await run(['import', file.path]), exitOk);
    expect(err.toString(), contains('рядок 2'));
    expect(await JsonGameStore(data).loadAll(), hasLength(3));
  });

  test('import відсутнього файлу дає код 66', () async {
    final missing = p.join(directory.path, 'немає.csv');
    expect(await run(['import', missing]), exitFileError);
  });

  test('GameFilter поєднує умови', () {
    final filter = GameFilter.parse({
      publisherParameter: 'stonemaier games',
      maxTimeParameter: '60',
    });
    expect(filter.apply([azul, wings]), isEmpty);
    expect(
      const GameFilter(level: ComplexityLevel.light).matches(azul),
      isTrue,
    );
  });
}
