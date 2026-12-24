import 'identifiable.dart';

/// Сховище сутностей, які вміють повідомляти власний ідентифікатор.
class Repository<T extends Identifiable> {
  final Map<String, T> _items = {};

  /// Кладе [item], замінюючи попередній запис із тим самим ключем.
  void add(T item) => _items[item.id] = item;

  /// Шукає сутність за [id].
  T? findById(String id) => _items[id];

  /// Усі збережені сутності.
  Iterable<T> get all => _items.values;

  /// Відбирає сутності за умовою [test].
  Iterable<T> where(bool Function(T) test) => _items.values.where(test);

  /// Кількість записів.
  int get length => _items.length;
}
