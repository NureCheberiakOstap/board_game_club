/// Асинхронне сховище сутностей з імітацією затримки джерела даних.
library;

import '../model/repository.dart';

/// Затримка однієї операції сховища за замовчуванням.
const defaultLatency = Duration(milliseconds: 300);

/// Інтервал між сутностями в потоці [AsyncRepository.watchAll].
const defaultInterval = Duration(milliseconds: 100);

void _silent(String message) {}

/// Асинхронне сховище сутностей типу [T].
///
/// Кожна операція повертає [Future] і завершується після затримки [latency],
/// яка імітує звернення до файлу чи мережі. Дані зберігаються у
/// синхронному [Repository] з ЛР 2.
class AsyncRepository<T extends Identifiable>({
  /// Затримка кожної операції.
  final Duration latency = defaultLatency,

  /// Куди писати журнал операцій.
  final void Function(String message) log = _silent,
}) {
  /// Створює порожнє сховище із затримкою [latency].
  this;

  final _items = Repository<T>();

  /// Кількість сутностей, які вже збережено.
  int get length => _items.length;

  /// Повертає сутність з ідентифікатором [id] або `null`.
  Future<T?> load(String id) async {
    await _delay();
    return _items.findById(id);
  }

  /// Повертає всі сутності в порядку додавання.
  Future<List<T>> loadAll() async {
    await _delay();
    return _items.all.toList();
  }

  /// Зберігає [item]; сутність з тим самим ідентифікатором замінюється.
  Future<void> save(T item) async {
    await _delay();
    _items.add(item);
    log('збережено ${item.id}');
  }

  /// Зберігає всі сутності з [items] по черзі.
  Future<void> saveAll(Iterable<T> items) async {
    for (final item in items) {
      await save(item);
    }
  }

  /// Видаляє сутність з ідентифікатором [id] і повертає її.
  ///
  /// Кидає [StateError], якщо такої сутності немає.
  Future<T> delete(String id) async {
    await _delay();
    final removed = _items.remove(id);
    if (removed == null) {
      throw StateError('немає сутності з ідентифікатором $id');
    }
    log('видалено $id');
    return removed;
  }

  /// Видає збережені сутності по одній з інтервалом [interval].
  ///
  /// Генератор лінивий: тіло починає виконуватися лише після підписки.
  Stream<T> watchAll({Duration interval = defaultInterval}) async* {
    log('watchAll: генератор запущено');
    for (final item in _items.all.toList()) {
      await Future<void>.delayed(interval);
      yield item;
    }
  }

  Future<void> _delay() => Future<void>.delayed(latency);
}
