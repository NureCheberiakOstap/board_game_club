/// Події зміни стану примірників гри та потоки на їх основі.
library;

import 'dart:async';

import '../model/game_copy.dart';

/// Подія: примірник [copyId] гри [title] перейшов у стан [status].
class const CopyEvent(
  /// Інвентарний номер примірника.
  final String copyId,

  /// Назва гри.
  final String title,

  /// Новий стан примірника.
  final CopyStatus status,
) {
  /// Створює подію зміни стану.
  this;

  /// Створює подію з поточного стану примірника [copy].
  CopyEvent.of(GameCopy copy) : this(copy.id, copy.game.title, copy.status);

  @override
  String toString() => '$copyId «$title»: ${status.runtimeType}';
}

/// Журнал подій примірників на основі [StreamController].
///
/// Потік одноразової підписки: події, додані до появи слухача,
/// буферизуються контролером і не губляться.
class CopyEventLog() {
  /// Створює порожній журнал.
  this;

  final _controller = StreamController<CopyEvent>();

  /// Потік подій журналу.
  Stream<CopyEvent> get events => _controller.stream;

  /// Чи має потік слухача.
  bool get hasListener => _controller.hasListener;

  /// Записує поточний стан примірника [copy].
  void record(GameCopy copy) => _controller.add(CopyEvent.of(copy));

  /// Додає в потік помилку [error].
  void fail(Object error) => _controller.addError(error);

  /// Закриває журнал; слухачі отримають подію завершення.
  Future<void> close() => _controller.close();
}

/// Описи перших [count] видач примірників з потоку [events].
Stream<String> lendingFeed(Stream<CopyEvent> events, {int count = 2}) => events
    .where((e) => e.status is Borrowed)
    .map((e) => '${e.title} видано (${e.copyId})')
    .take(count);
