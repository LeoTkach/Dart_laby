import 'dart:async';

import 'stock_item.dart';

/// Подія зміни залишку на складі.
typedef StockEvent = ({String sku, int quantity, String kind});

/// Джерело подій складу. Контролер буферизує події до першої підписки.
class StockEvents {
  /// Створює контролер одноразової підписки.
  StockEvents() : _controller = StreamController<StockEvent>();

  final StreamController<StockEvent> _controller;

  /// Потік подій.
  Stream<StockEvent> get stream => _controller.stream;

  /// Додає подію зміни залишку.
  void changed(StockItem item, {String kind = 'зміна'}) {
    _controller.add((sku: item.sku, quantity: item.quantity, kind: kind));
  }

  /// Додає помилку в середину потоку.
  void fail(Object error) {
    _controller.addError(error);
  }

  /// Закриває контролер.
  Future<void> close() => _controller.close();
}

/// Широкомовне джерело тих самих подій.
class BroadcastStockEvents {
  /// Створює широкомовний контролер.
  BroadcastStockEvents()
    : _controller = StreamController<StockEvent>.broadcast();

  final StreamController<StockEvent> _controller;

  /// Потік, на який можна підписатися кілька разів.
  Stream<StockEvent> get stream => _controller.stream;

  /// Додає подію.
  void changed(StockItem item) {
    _controller.add((sku: item.sku, quantity: item.quantity, kind: 'зміна'));
  }

  /// Закриває контролер.
  Future<void> close() => _controller.close();
}
