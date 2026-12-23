import 'dart:async';
import 'dart:isolate';

import 'package:board_game_club/board_game_club.dart';

const searchId = 'азул-2017';
const demoLatency = Duration(milliseconds: 100);
const simulatedEvenings = 5_000_000;
const tickInterval = Duration(milliseconds: 100);
const topGames = 3;

Future<void> main() async {
  final today = DateTime.now().dateOnly;
  final games = onlyValid(parseAll(rawGames).games, today: today);
  await demoRepository(games);
  await demoConcurrency(games);
  await demoGenerator(games);
  await demoController(sampleCopies(games, today));
  await demoIsolate(games);
}

Future<void> demoRepository(List<Game> games) async {
  printSection('1. Асинхронне сховище');
  var verbose = true;
  final repository = AsyncRepository<Game>(
    latency: demoLatency,
    log: (message) => verbose ? print('  [сховище] $message') : null,
  );

  unawaited(repository.save(games[0]));
  print('Після save без await: ігор у сховищі ${repository.length}');
  await repository.save(games[1]);
  print('Після save з await: ігор у сховищі ${repository.length}');

  verbose = false;
  await repository.saveAll(games.skip(2));
  verbose = true;
  print('Збережено всі ігри: ${repository.length}');
  final found = await repository.load(searchId);
  print('load($searchId): $found');
  print('load(невідома-гра): ${await repository.load('невідома-гра')}');
  final removed = await repository.delete(searchId);
  print('Видалено: ${removed.title}, залишилось ${repository.length}');
}

Future<void> demoConcurrency(List<Game> games) async {
  printSection('2. Послідовно чи одночасно');
  final repository = AsyncRepository<Game>(latency: operationLatency);
  await repository.saveAll(games.take(3));
  final ids = games.take(3).map((g) => g.id).toList();
  final timing = await measureLoads(repository, ids);
  print('Три load по ${operationLatency.inMilliseconds} мс:');
  print('  послідовні await: ${timing.sequential.inMilliseconds} мс');
  print('  Future.wait:      ${timing.parallel.inMilliseconds} мс');

  printSection('3. Помилка в групі операцій');
  final withMissing = [ids[0], 'невідома-гра', ids[2]];
  print('Future.wait → ${await loadWithFutureWait(repository, withMissing)}');
  print('.wait → ${await loadWithParallelWait(repository, withMissing)}');

  printSection('4. try/catch без await');
  await runZonedGuarded(
    () async => print(await deleteWithoutAwait(repository, 'невідома-гра')),
    (error, stack) => print('Зона отримала неперехоплену помилку: $error'),
  );
}

Future<void> demoGenerator(List<Game> games) async {
  printSection('5. Лінивий генератор async*');
  var verbose = false;
  final repository = AsyncRepository<Game>(
    latency: Duration.zero,
    log: (message) => verbose ? print('  [сховище] $message') : null,
  );
  await repository.saveAll(games.take(4));
  verbose = true;

  final stream = repository.watchAll();
  print('Потік створено, чекаємо ${demoLatency.inMilliseconds} мс');
  await Future<void>.delayed(demoLatency);
  print('Підписуємося через await for');
  await for (final game in stream) {
    print('  ${game.title}');
  }
}

Future<void> demoController(List<GameCopy> copies) async {
  printSection('6. StreamController і listen()');
  final log = CopyEventLog();
  copies.take(3).forEach(log.record);
  print('Додано 3 події, слухач є: ${log.hasListener}');
  final subscription = log.events.listen((e) => print('  listen: $e'));
  await Future<void>.delayed(Duration.zero);
  log.record(copies[3]);
  await Future<void>.delayed(Duration.zero);
  await subscription.cancel();
  print('Підписку скасовано, слухач є: ${log.hasListener}');
  log.record(copies[4]);
  await log.close();

  printSection('7. Помилка посеред потоку');
  final forAwait = filledWithError(copies);
  try {
    await for (final event in forAwait.events) {
      print('  await for: $event');
    }
  } on StateError catch (e) {
    print('  await for зупинився: ${e.message}');
  }

  final forListen = filledWithError(copies);
  final done = Completer<void>();
  final listening = forListen.events.listen(
    (e) => print('  listen: $e'),
    onError: (Object e) => print('  listen отримав помилку: $e'),
    onDone: done.complete,
    cancelOnError: false,
  );
  await done.future;
  await listening.cancel();
  print('  listen дочитав потік до кінця');

  printSection('8. Одноразова і широкомовна підписка');
  final single = CopyEventLog();
  final first = single.events.listen(print);
  try {
    single.events.listen(print);
  } on StateError catch (e) {
    print('Друга підписка на одноразовий потік: $e');
  }
  await first.cancel();
  await single.close();

  final broadcastLog = CopyEventLog();
  final shared = broadcastLog.events.asBroadcastStream();
  final a = shared.listen((e) => print('  слухач A: $e'));
  final b = shared.listen((e) => print('  слухач B: $e'));
  copies.take(2).forEach(broadcastLog.record);
  await Future<void>.delayed(Duration.zero);
  await a.cancel();
  await b.cancel();
  await broadcastLog.close();

  printSection('9. Конвеєр where → map → take');
  final feedLog = CopyEventLog();
  copies.forEach(feedLog.record);
  await for (final line in lendingFeed(feedLog.events)) {
    print('  $line');
  }
  await feedLog.close();
}

Future<void> demoIsolate(List<Game> games) async {
  printSection('10. Важке обчислення: головний ізолят і Isolate.run');
  var ticks = 0;
  final timer = Timer.periodic(tickInterval, (_) => ticks++);
  final stopwatch = Stopwatch()..start();

  final local = simulateEvenings(games, evenings: simulatedEvenings);
  final localTime = stopwatch.elapsedMilliseconds;
  final localTicks = ticks;
  await Future<void>.delayed(Duration.zero);

  ticks = 0;
  stopwatch.reset();
  final isolated = await Isolate.run(
    () => simulateEvenings(games, evenings: simulatedEvenings),
  );
  final isolatedTime = stopwatch.elapsedMilliseconds;
  final isolatedTicks = ticks;
  timer.cancel();

  print(
    'Вечорів: $simulatedEvenings, партій за вечір: '
    '${local.playsPerEvening.toStringAsFixed(2)}',
  );
  print('У головному ізоляті: $localTime мс, тіків таймера: $localTicks');
  print('В Isolate.run:       $isolatedTime мс, тіків таймера: $isolatedTicks');
  print('Результати однакові: ${local.totalPlays == isolated.totalPlays}');
  for (final MapEntry(:key, :value) in isolated.top(topGames)) {
    print('  $key — $value партій');
  }

  printSection('11. Глобальна змінна та ізолят');
  final before = simulationRuns;
  final inside = await Isolate.run(() {
    simulateEvenings(games, evenings: 1);
    return simulationRuns;
  });
  print('simulationRuns у головному ізоляті до Isolate.run: $before');
  print('simulationRuns всередині Isolate.run після запуску: $inside');
  print('simulationRuns у головному ізоляті після: $simulationRuns');
}

CopyEventLog filledWithError(List<GameCopy> copies) {
  final log = CopyEventLog();
  copies.take(2).forEach(log.record);
  log.fail(StateError('збій під час запису події'));
  copies.skip(2).take(2).forEach(log.record);
  unawaited(log.close());
  return log;
}

void printSection(String title) => print('\n=== $title ===');
