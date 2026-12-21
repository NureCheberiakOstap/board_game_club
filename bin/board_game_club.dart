import 'dart:async';

import 'package:board_game_club/analytics.dart';
import 'package:board_game_club/async_experiments.dart';
import 'package:board_game_club/async_repository.dart';
import 'package:board_game_club/extensions.dart';
import 'package:board_game_club/game.dart';
import 'package:board_game_club/game_copy.dart';
import 'package:board_game_club/member.dart';
import 'package:board_game_club/report.dart';
import 'package:board_game_club/repository.dart';
import 'package:board_game_club/sample_data.dart';
import 'package:board_game_club/validation.dart';

const companySize = 2;
const longGameMinutes = 90;
const heavyComplexity = 3.5;
const searchId = 'азул-2017';
const lab2Flag = '--lab2';
const demoLatency = Duration(milliseconds: 100);

Future<void> main(List<String> args) async {
  final today = DateTime.now().dateOnly;
  if (args.contains(lab2Flag)) {
    runLab2(today);
    return;
  }

  final games = onlyValid(parseAll(rawGames).games, today: today);
  await demoRepository(games);
  await demoConcurrency(games);
}

Future<void> demoRepository(List<Game> games) async {
  printSection('1. Асинхронне сховище');
  final repository = AsyncRepository<Game>(
    latency: demoLatency,
    log: (message) => print('  [сховище] $message'),
  );

  unawaited(repository.save(games[0]));
  print('Після save без await: ігор у сховищі ${repository.length}');
  await repository.save(games[1]);
  print('Після save з await: ігор у сховищі ${repository.length}');

  await repository.saveAll(games.skip(2));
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

void runLab2(DateTime today) {
  printSection('1. Розбір вхідних рядків');
  final (games: parsedGames, :errors) = parseAll(rawGames);
  print('Рядків: ${rawGames.length}, розібрано ігор: ${parsedGames.length}');
  errors.forEach(print);
  print(parsedGames.first);
  final first = Game.cached(rawGames.first);
  print(
    "Game.cached повертає той самий об'єкт: "
    '${identical(first, Game.cached(rawGames.first))}',
  );
  final duplicates = {
    Game.fromCsv(rawGames.first),
    Game.fromCsv(rawGames.first),
  };
  print('Дві окремо розібрані копії в Set: ${duplicates.length}');

  printSection('2. Перевірка діапазонів');
  for (final game in parsedGames) {
    final problems = validateGame(game, today: today);
    if (problems.isNotEmpty) {
      print('${game.title}: ${problems.join('; ')}');
    }
  }
  final games = onlyValid(parsedGames, today: today);
  print('Коректних ігор: ${games.length}');

  printSection('3. Конвеєри обробки');
  final forTwo = shortTitles(playableBy(games, companySize));
  print('Ігри на $companySize гравців: ${forTwo.join(', ')}');
  print('Середня складність: ${averageComplexity(games).toStringAsFixed(2)}');
  print('Сумарний час партій: ${formatDuration(totalPlayTime(games))}');
  final (:shortest, :longest) = playTimeExtremes(games);
  if (shortest != null && longest != null) {
    print(
      'Найкоротша партія: ${shortest.title} — ${shortest.playTimeMinutes} хв',
    );
    print('Найдовша партія: ${longest.title} — ${longest.playTimeMinutes} хв');
  }
  final isLong = longerThan(longGameMinutes);
  print('Ігор довших за $longGameMinutes хв: ${games.where(isLong).length}');

  printSection('4. Групування за видавцем');
  final byPublisher = groupByPublisher(games);
  final complexity = complexityByPublisher(games);
  for (final publisher in byPublisher.keys) {
    final count = byPublisher[publisher]?.length ?? 0;
    final average = complexity[publisher]?.toStringAsFixed(2);
    print('$publisher: ігор $count, середня складність $average');
  }

  printSection('5. Сортування');
  final byYear = sortedBy(games, (g) => g.year);
  print('За роком (зростання): ${shortTitles(byYear).join(', ')}');
  final byTime = sortedBy(games, (g) => g.playTimeMinutes, ascending: false);
  print('За тривалістю (спадання): ${shortTitles(byTime).join(', ')}');

  printSection('6. Звіт');
  print(buildReport(games, today: today));
  print(buildReport(games, today: today, topCount: 3, ascending: true));

  printSection('7. Примірники та їхні стани');
  final copies = sampleCopies(games, today);
  for (final copy in copies) {
    print(
      '${copy.id} ${copy.game.title}: ${copy.status.describe(today)}, '
      'штраф ${penalty(copy.status, today)} грн',
    );
  }
  final (lendable, total) = countLendable(copies);
  print('Можна видати: $lendable з $total');
  copies.map((c) => reminder(c, today)).nonNulls.forEach(print);

  printSection('8. Рекомендації');
  for (final game in games) {
    print('${game.title} (${game.level.label}): ${recommend(game)}');
  }

  printSection('9. Сховища та контакти');
  final gameRepository = Repository<Game>()..addAll(games);
  final memberRepository = Repository<Member>()..addAll(sampleMembers);
  print('Ігор: ${gameRepository.length}, членів: ${memberRepository.length}');
  print('Пошук $searchId: ${gameRepository.findById(searchId)}');
  final heavy = gameRepository.where((g) => g.complexity >= heavyComplexity);
  print('Найскладніші: ${heavy.map((g) => g.id).join(', ')}');
  for (final member in memberRepository.all) {
    final mark = member.hasValidPhone ? '' : ' (неправильний номер)';
    print('${member.name} — ${member.contactLine}$mark');
  }
  print('Власник гри: ${games.first.contactLine}');
}

void printSection(String title) => print('\n=== $title ===');
