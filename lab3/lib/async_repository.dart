import 'identifiable.dart';

/// Асинхронне сховище сутностей предметної області.
class AsyncRepository<T extends Identifiable> {
  /// [delay] імітує звертання до диска. У тестах його можна зменшити.
  AsyncRepository({this.delay = const Duration(milliseconds: 300)});

  /// Пауза перед кожною операцією.
  final Duration delay;

  final Map<String, T> _items = {};

  /// Повертає сутність за ідентифікатором [id] або `null`.
  Future<T?> load(String id) async {
    await Future<void>.delayed(delay);
    return _items[id];
  }

  /// Зберігає [item]. Попередній запис із тим самим ключем замінюється.
  Future<void> save(T item) async {
    await Future<void>.delayed(delay);
    _items[item.id] = item;
  }

  /// Видаляє запис за [id]. Повертає `true`, якщо запис був.
  Future<bool> delete(String id) async {
    await Future<void>.delayed(delay);
    return _items.remove(id) != null;
  }

  /// Видає сутності по одній у міру «надходження».
  Stream<T> watchAll({
    Duration gap = const Duration(milliseconds: 100),
  }) async* {
    for (final item in _items.values) {
      await Future<void>.delayed(gap);
      yield item;
    }
  }

  /// Поточна кількість записів без затримки. Потрібна тестам і звіту.
  int get length => _items.length;
}
