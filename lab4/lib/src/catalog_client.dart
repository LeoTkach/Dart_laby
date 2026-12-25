import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import 'stock_item.dart';

/// Відповідь сервера з кодом, відмінним від 2xx.
class HttpStatusException implements Exception {
  /// [statusCode] це код, який повернув сервер.
  HttpStatusException(this.statusCode);

  /// Код відповіді HTTP.
  final int statusCode;

  @override
  String toString() => 'HttpStatusException: $statusCode';
}

/// Зовнішній каталог товарів. У тестах підміняється.
abstract class ProductSource {
  /// Забирає порцію товарів.
  Future<List<StockItem>> fetch();
}

/// Каталог DummyJSON. Ключ не потрібен.
class DummyJsonCatalog implements ProductSource {
  /// [client] закриває викликач, бо один клієнт служить на кілька запитів.
  DummyJsonCatalog(
    this.client, {
    this.now,
    this.timeout = defaultTimeout,
  });

  /// Скільки чекати відповідь, перш ніж кинути [TimeoutException].
  static const defaultTimeout = Duration(seconds: 8);

  /// Клієнт пакета http.
  final http.Client client;

  /// Годинник для дати постачання. Товар із каталогу не має власної дати.
  final DateTime Function()? now;

  /// Ліміт очікування одного GET.
  final Duration timeout;

  static final _uri = Uri.parse('https://dummyjson.com/products?limit=8');

  @override
  Future<List<StockItem>> fetch() async {
    final http.Response response;
    try {
      response = await client.get(_uri).timeout(timeout);
    } on SocketException {
      rethrow;
    } on http.ClientException {
      rethrow;
    } on TimeoutException {
      rethrow;
    }

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw HttpStatusException(response.statusCode);
    }

    final Object? decoded;
    try {
      decoded = jsonDecode(response.body);
    } on FormatException {
      rethrow;
    }
    try {
      final root = decoded as Map<String, Object?>;
      final products = root['products'] as List<Object?>;
      final supplied = (now ?? DateTime.now)().toUtc();
      return [
        for (final entry in products)
          _productToItem(entry as Map<String, Object?>, supplied),
      ];
    } on TypeError {
      throw const FormatException('тіло відповіді має неправильну форму');
    }
  }

  StockItem _productToItem(Map<String, Object?> product, DateTime supplied) {
    try {
      final id = product['id'] as int;
      return StockItem(
        sku: 'API-$id',
        name: product['title'] as String,
        category: product['category'] as String,
        quantity: product['stock'] as int,
        price: (product['price'] as num).toDouble(),
        suppliedOn: supplied,
      );
    } on TypeError {
      throw const FormatException('товар у каталозі має неправильну форму');
    }
  }
}
