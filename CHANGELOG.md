## 4.0.0

- Лабораторна робота 4: модульний застосунок і HTTP-сервіс.
- **Несумісна зміна:** реалізацію перенесено в `lib/src/`, імпортувати треба
  фасад `package:board_game_club/board_game_club.dart`.
- **Несумісна зміна:** `dart run` більше не показує демонстрації; прапорець
  `--lab2` замінено на `example/lab2.dart` і `example/lab3.dart`.
- Додано команди `list`, `add`, `import`, `check`, `report`, `info`, коди
  завершення й виведення помилок у `stderr`.
- Додано `Game.toJson`, `Game.fromJson`, сховище `JsonGameStore` і потокове
  читання CSV `readGames`.
- Додано `ArticleClient` для довідок з Вікіпедії з трьома рівнями відмов.
- Додано HTTP-сервіс: `GET /items`, `GET /items/<id>`, `POST /items`.

## 3.0.0

- Лабораторна робота 3: асинхронна та паралельна обробка даних.
- Додано `AsyncRepository<T>` (load, loadAll, save, delete, генератор
  `watchAll`), експерименти з `Future.wait`, `.wait` і `ParallelWaitError`,
  журнал подій `CopyEventLog` на `StreamController`, конвеєр `lendingFeed`,
  моделювання вечорів `simulateEvenings` в `Isolate.run`.
- Увімкнено лінти `unawaited_futures` і `discarded_futures`.
- Вивід ЛР 2 доступний через `dart run board_game_club --lab2`.

## 2.0.0

- Лабораторна робота 2: об'єктно-орієнтована модель предметної області.
- Запис `Game` замінено незмінним класом із первинним конструктором,
  `Game.fromCsv`, `Game.cached`, `==` і `hashCode`.
- Додано `ComplexityLevel`, запечатану ієрархію `CopyStatus`, `GameCopy`,
  `Member`, домішку `ContactPhone`, розширення `ClubDate` і `Slug`,
  узагальнене сховище `Repository<T extends Identifiable>`.

## 1.0.0

- Лабораторна робота 1: функції, колекції, рядки й дати.
