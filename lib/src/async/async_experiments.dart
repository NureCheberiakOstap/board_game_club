/// Вимірювання й обробка помилок групи асинхронних операцій.
library;

import 'dart:async';

import '../model/repository.dart';
import 'async_repository.dart';

/// Тривалість однієї операції в експерименті з послідовним і одночасним
/// виконанням.
const operationLatency = Duration(milliseconds: 500);

/// Час виконання однакових операцій послідовно та одночасно.
typedef Timing = ({Duration sequential, Duration parallel});

/// Повертає сутність [id] зі сховища [repository] або кидає [StateError].
Future<T> require<T extends Identifiable>(
  AsyncRepository<T> repository,
  String id,
) async =>
    await repository.load(id) ?? (throw StateError('у сховищі немає $id'));

/// Завантажує сутності [ids] спершу послідовно, потім одночасно, і
/// вимірює час обох варіантів.
Future<Timing> measureLoads<T extends Identifiable>(
  AsyncRepository<T> repository,
  List<String> ids,
) async {
  final stopwatch = Stopwatch()..start();
  for (final id in ids) {
    await repository.load(id);
  }
  final sequential = stopwatch.elapsed;

  stopwatch.reset();
  await Future.wait(ids.map(repository.load));
  final parallel = stopwatch.elapsed;

  return (sequential: sequential, parallel: parallel);
}

/// Завантажує [ids] через [Future.wait] і повертає опис результату.
///
/// [Future.wait] кидає лише першу помилку, а результати успішних
/// операцій при цьому втрачаються.
Future<String> loadWithFutureWait<T extends Identifiable>(
  AsyncRepository<T> repository,
  List<String> ids,
) async {
  try {
    final items = await Future.wait(ids.map((id) => require(repository, id)));
    return 'усі завантажено: ${items.map((i) => i.id).join(', ')}';
  } on StateError catch (e) {
    return 'помилка: ${e.message}';
  }
}

/// Завантажує [ids] через розширення `.wait` і повертає опис результату.
///
/// [ParallelWaitError] містить і значення успішних операцій, і помилки
/// невдалих, кожне на своїй позиції.
Future<String> loadWithParallelWait<T extends Identifiable>(
  AsyncRepository<T> repository,
  List<String> ids,
) async {
  try {
    final items = await [for (final id in ids) require(repository, id)].wait;
    return 'усі завантажено: ${items.map((i) => i.id).join(', ')}';
  } on ParallelWaitError<List<T?>, List<AsyncError?>> catch (e) {
    final lines = <String>[];
    for (final (i, id) in ids.indexed) {
      final error = e.errors[i];
      final status = error == null ? 'завантажено' : 'помилка ${error.error}';
      lines.add('  [$i] $id: $status');
    }
    return 'частково:\n${lines.join('\n')}';
  }
}

/// Видаляє [id] без `await` усередині `try` і повертає, що встиг
/// перехопити `catch`.
///
/// Помилка виникає вже після виходу з блоку `try`, тому `catch` її не
/// бачить: вона потрапляє до зони як неперехоплена.
Future<String> deleteWithoutAwait<T extends Identifiable>(
  AsyncRepository<T> repository,
  String id,
) async {
  var caught = 'catch нічого не спіймав';
  try {
    unawaited(repository.delete(id));
  } on StateError catch (e) {
    caught = 'catch спіймав: ${e.message}';
  }
  await Future<void>.delayed(repository.latency * 2);
  return caught;
}
