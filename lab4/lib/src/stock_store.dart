import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;

import 'stock_item.dart';

/// Файл JSON зі списком товарів.
class StockStore {
  /// [directory] це каталог даних, файл завжди називається `stock.json`.
  StockStore(String directory) : file = File(p.join(directory, 'stock.json'));

  /// Файл сховища. Шлях зібраний через пакет path.
  final File file;

  /// Усі товари з файлу. Порожній файл і відсутній файл дають порожній список.
  Future<List<StockItem>> loadAll() async {
    if (!file.existsSync()) {
      return [];
    }
    final text = await file.readAsString();
    if (text.trim().isEmpty) {
      return [];
    }
    final Object? decoded;
    try {
      decoded = jsonDecode(text);
    } on FormatException {
      throw FormatException('stock.json не є коректним JSON', text);
    }
    try {
      final list = decoded as List<Object?>;
      return [
        for (final entry in list)
          StockItem.fromJson(entry as Map<String, Object?>),
      ];
    } on TypeError {
      throw const FormatException('stock.json має неправильну форму');
    }
  }

  /// Записує весь список. Попередній вміст замінюється.
  Future<void> saveAll(List<StockItem> items) async {
    await file.parent.create(recursive: true);
    final encoded = jsonEncode([for (final item in items) item.toJson()]);
    await file.writeAsString('$encoded\n');
  }

  /// Товар за артикулом або `null`, якщо такого немає.
  Future<StockItem?> findBySku(String sku) async {
    final items = await loadAll();
    for (final item in items) {
      if (item.sku == sku) {
        return item;
      }
    }
    return null;
  }

  /// Додає товар. Повторний артикул відхиляється.
  Future<void> add(StockItem item) async {
    final items = await loadAll();
    if (items.any((existing) => existing.sku == item.sku)) {
      throw StateError('артикул ${item.sku} уже є');
    }
    items.add(item);
    await saveAll(items);
  }

  /// Фільтр за категорією і мінімальною кількістю. Порожній параметр не ріже.
  Future<List<StockItem>> filter({String? category, int? minQuantity}) async {
    final items = await loadAll();
    return [
      for (final item in items)
        if (_matches(item, category, minQuantity)) item,
    ];
  }

  bool _matches(StockItem item, String? category, int? minQuantity) {
    if (category != null && category.isNotEmpty && item.category != category) {
      return false;
    }
    if (minQuantity != null && item.quantity < minQuantity) {
      return false;
    }
    return true;
  }
}

/// Читає великий текстовий файл поставок рядок за рядком, не цілком у пам'ять.
Future<List<StockItem>> readDeliveryLines(String path) async {
  final lines = File(path)
      .openRead()
      .transform(utf8.decoder)
      .transform(const LineSplitter());
  final items = <StockItem>[];
  await for (final line in lines) {
    if (line.trim().isEmpty) {
      continue;
    }
    items.add(StockItem.parseLine(line));
  }
  return items;
}
