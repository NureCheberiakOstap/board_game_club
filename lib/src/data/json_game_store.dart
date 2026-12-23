/// Сховище ігор у файлі формату JSON.
library;

import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;

import '../model/game.dart';
import '../model/repository.dart';
import 'game_store.dart';

/// Шлях до файлу даних за замовчуванням, відносно поточного каталогу.
final defaultDataPath = p.join('data', 'games.json');

const _encoder = JsonEncoder.withIndent('  ');
const _temporarySuffix = '.tmp';

/// Сховище, що тримає ігри у файлі [path] як масив об'єктів JSON.
///
/// Зміни виконуються по черзі, тому одночасні запити до HTTP-сервісу не
/// затирають результати один одного.
class JsonGameStore(
  /// Шлях до файлу даних.
  final String path,
) implements GameStore {
  /// Створює сховище у файлі [path]; сам файл з'являється при першому
  /// записі.
  this;

  Future<void> _pending = Future<void>.value();

  /// Читає всі ігри; якщо файлу ще немає, повертає порожній список.
  ///
  /// Кидає [FormatException], якщо вміст файлу пошкоджено.
  @override
  Future<List<Game>> loadAll() async {
    final file = File(path);
    if (!await file.exists()) return [];
    final decoded = jsonDecode(await file.readAsString());
    if (decoded is! List<dynamic>) {
      throw FormatException('у файлі $path очікується масив ігор');
    }
    return [
      for (final item in decoded)
        if (item is Map<String, dynamic>)
          Game.fromJson(item)
        else
          throw FormatException('у файлі $path елемент "$item" не є грою'),
    ];
  }

  @override
  Future<Game?> load(String id) async => (await _loadIndex()).findById(id);

  @override
  Future<bool> add(Game game) => _update((games) {
    if (games.findById(game.id) != null) return false;
    games.add(game);
    return true;
  });

  @override
  Future<void> saveAll(Iterable<Game> games) => _update((stored) {
    stored.addAll(games);
    return true;
  });

  Future<Repository<Game>> _loadIndex() async =>
      Repository<Game>()..addAll(await loadAll());

  Future<bool> _update(bool Function(Repository<Game> games) change) {
    final result = _pending.then((_) async {
      final games = await _loadIndex();
      final changed = change(games);
      if (changed) await _write(games.all);
      return changed;
    });
    _pending = result.then<void>((_) {}, onError: (Object _) {});
    return result;
  }

  Future<void> _write(Iterable<Game> games) async {
    await Directory(p.dirname(path)).create(recursive: true);
    final temporary = File('$path$_temporarySuffix');
    await temporary.writeAsString(
      _encoder.convert([for (final game in games) game.toJson()]),
      flush: true,
    );
    await temporary.rename(path);
  }
}
