/// Узагальнене сховище сутностей з ідентифікатором.
library;

/// Сутність, яка вміє повідомити власний ідентифікатор.
abstract class const Identifiable() {
  /// Конструктор для підкласів.
  this;

  /// Унікальний ідентифікатор сутності.
  String get id;
}

/// Сховище сутностей типу [T], проіндексованих за [Identifiable.id].
class Repository<T extends Identifiable>() {
  /// Створює порожнє сховище.
  this;

  final Map<String, T> _items = {};

  /// Кількість сутностей у сховищі.
  int get length => _items.length;

  /// Усі сутності в порядку додавання.
  Iterable<T> get all => _items.values;

  /// Додає [item]; сутність з тим самим ідентифікатором замінюється.
  void add(T item) => _items[item.id] = item;

  /// Додає всі сутності з [items].
  void addAll(Iterable<T> items) => items.forEach(add);

  /// Повертає сутність з ідентифікатором [id] або `null`.
  T? findById(String id) => _items[id];

  /// Повертає сутності, що задовольняють умову [test].
  Iterable<T> where(bool Function(T item) test) => _items.values.where(test);

  /// Видаляє сутність з ідентифікатором [id]; повертає видалену або `null`.
  T? remove(String id) => _items.remove(id);
}
