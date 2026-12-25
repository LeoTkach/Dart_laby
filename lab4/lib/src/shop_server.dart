import 'dart:convert';

import 'package:shelf/shelf.dart';
import 'package:shelf_router/shelf_router.dart';

import 'stock_item.dart';
import 'stock_store.dart';

/// Журнал запитів. Пише метод, шлях і код відповіді.
Middleware requestLog(void Function(String line) write) {
  return (Handler inner) {
    return (Request request) async {
      final response = await inner(request);
      write(
        '${request.method} ${request.requestedUri.path} ${response.statusCode}',
      );
      return response;
    };
  };
}

/// Маршрути складу. Обробники живуть у lib, щоб їх можна було тестувати.
Handler buildHandler(StockStore store, {void Function(String line)? log}) {
  final router = Router();

  router.get('/items', (Request request) async {
    final category = request.url.queryParameters['category'];
    final minRaw = request.url.queryParameters['minQty'];
    final minQuantity = minRaw == null ? null : int.tryParse(minRaw);
    if (minRaw != null && minQuantity == null) {
      return _json(400, {'error': 'minQty має бути цілим числом'});
    }
    try {
      final items =
          await store.filter(category: category, minQuantity: minQuantity);
      return _json(200, [for (final item in items) item.toJson()]);
    } on FormatException catch (error) {
      return _json(500, {'error': error.message});
    }
  });

  router.get('/items/<sku>', (Request request, String sku) async {
    final StockItem? item;
    try {
      item = await store.findBySku(sku);
    } on FormatException catch (error) {
      return _json(500, {'error': error.message});
    }
    if (item == null) {
      return _json(404, {'error': 'немає артикула $sku'});
    }
    return _json(200, item.toJson());
  });

  router.post('/items', (Request request) async {
    final Object? decoded;
    try {
      decoded = jsonDecode(await request.readAsString());
    } on FormatException {
      return _json(400, {'error': 'тіло не є JSON'});
    }
    if (decoded is! Map<String, Object?>) {
      return _json(400, {'error': 'очікується обʼєкт JSON'});
    }
    final StockItem item;
    try {
      item = StockItem.fromJson(decoded);
    } on TypeError {
      return _json(400, {'error': 'поля товару мають хибний тип'});
    } on FormatException catch (error) {
      return _json(400, {'error': error.message});
    }
    try {
      await store.add(item);
    } on FormatException catch (error) {
      return _json(500, {'error': error.message});
    } on StateError catch (error) {
      return _json(409, {'error': error.message});
    }
    return _json(201, item.toJson());
  });

  var pipeline = const Pipeline();
  if (log != null) {
    pipeline = pipeline.addMiddleware(requestLog(log));
  }
  return pipeline.addHandler(router.call);
}

Response _json(int status, Object? body) {
  return Response(
    status,
    body: jsonEncode(body),
    headers: {'content-type': 'application/json; charset=utf-8'},
  );
}
