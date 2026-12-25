import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:shelf/shelf.dart';
import 'package:test/test.dart';

import 'package:shop_stock/shop_stock.dart';

void main() {
  late Directory temp;

  setUp(() async {
    temp = await Directory.systemTemp.createTemp('shop_stock_');
  });

  tearDown(() async {
    if (temp.existsSync()) {
      await temp.delete(recursive: true);
    }
  });

  StockItem sample() {
    return StockItem(
      sku: 'TEA-1',
      name: 'Чай',
      category: 'напої',
      quantity: 12,
      price: 45.5,
      suppliedOn: DateTime.utc(2026, 12, 1),
    );
  }

  test('toJson і fromJson зберігають поля', () {
    final item = sample();
    final restored = StockItem.fromJson(item.toJson());
    expect(restored.sku, item.sku);
    expect(restored.name, item.name);
    expect(restored.category, item.category);
    expect(restored.quantity, item.quantity);
    expect(restored.price, closeTo(item.price, 0.001));
    expect(restored.suppliedOn, item.suppliedOn);
  });

  test('parseLine відхиляє короткий рядок', () {
    expect(() => StockItem.parseLine('лише|три|поля'), throwsFormatException);
  });

  test('сховище повертає порожній список, якщо файлу немає', () async {
    final store = StockStore(temp.path);
    expect(await store.loadAll(), isEmpty);
  });

  test('add і findBySku працюють, повторний артикул відхиляється', () async {
    final store = StockStore(temp.path);
    await store.add(sample());
    final found = await store.findBySku('TEA-1');
    expect(found?.name, 'Чай');
    expect(() => store.add(sample()), throwsStateError);
  });

  test('filter ріже за категорією і мінімальною кількістю', () async {
    final store = StockStore(temp.path);
    await store.add(sample());
    await store.add(
      StockItem(
        sku: 'RICE-1',
        name: 'Рис',
        category: 'крупи',
        quantity: 2,
        price: 30,
        suppliedOn: DateTime.utc(2026, 11, 2),
      ),
    );
    final drinks = await store.filter(category: 'напої');
    expect(drinks, hasLength(1));
    final many = await store.filter(minQuantity: 10);
    expect(many.single.sku, 'TEA-1');
  });

  test('readDeliveryLines читає файл через openRead', () async {
    final path = '${temp.path}/deliveries.txt';
    await File(path).writeAsString(
      'MILK-1|Молоко|напої|6|32.0|2026-12-02\n\nBREAD-1|Хліб|випічка|20|18.5|2026-12-03\n',
    );
    final items = await readDeliveryLines(path);
    expect(items, hasLength(2));
    expect(items.first.sku, 'MILK-1');
    expect(items.last.quantity, 20);
  });

  test('list без даних пише, що нічого не знайдено', () async {
    final out = StringBuffer();
    final code = await ShopCli(output: out).run(['--file', temp.path, 'list']);
    expect(code, 0);
    expect(out.toString(), contains('нічого не знайдено'));
  });

  test('допомога повертає 0 і згадує команди', () async {
    final out = StringBuffer();
    final code = await ShopCli(output: out).run(['--help']);
    expect(code, 0);
    expect(out.toString(), contains('import-api'));
  });

  test('битий min-qty дає код 64', () async {
    final err = StringBuffer();
    final code = await ShopCli(error: err).run([
      '--file',
      temp.path,
      'list',
      '--min-qty',
      'багато',
    ]);
    expect(code, 64);
    expect(err.toString(), contains('min-qty'));
  });

  test('каталог перетворює JSON DummyJSON у товари', () async {
    final client = _ScriptedClient(
      http.Response.bytes(
        utf8.encode(
          jsonEncode({
            'products': [
              {
                'id': 7,
                'title': 'Цукор',
                'category': 'крупи',
                'stock': 4,
                'price': 28,
              },
            ],
          }),
        ),
        200,
        headers: {'content-type': 'application/json; charset=utf-8'},
      ),
    );
    final catalog = DummyJsonCatalog(
      client,
      now: () => DateTime.utc(2026, 12, 16),
    );
    final items = await catalog.fetch();
    expect(items.single.sku, 'API-7');
    expect(items.single.quantity, 4);
    expect(client.calls, 1);
  });

  test('код не 2xx стає HttpStatusException', () async {
    final catalog = DummyJsonCatalog(_ScriptedClient(http.Response('no', 503)));
    expect(catalog.fetch, throwsA(isA<HttpStatusException>()));
  });

  test('бите тіло відповіді лишається FormatException', () async {
    final catalog = DummyJsonCatalog(_ScriptedClient(http.Response('{', 200)));
    expect(catalog.fetch, throwsFormatException);
  });

  test('немає зʼєднання лишається ClientException', () async {
    final catalog = DummyJsonCatalog(
      _ScriptedClient(null, error: http.ClientException('відмова')),
    );
    expect(catalog.fetch, throwsA(isA<http.ClientException>()));
  });

  test('тіло не тієї форми стає FormatException', () async {
    final catalog = DummyJsonCatalog(
      _ScriptedClient(http.Response('{"products":{}}', 200)),
    );
    expect(catalog.fetch, throwsFormatException);
  });

  test('запит без відповіді дає TimeoutException', () async {
    final catalog = DummyJsonCatalog(
      _SlowClient(),
      timeout: const Duration(milliseconds: 20),
    );
    expect(catalog.fetch, throwsA(isA<TimeoutException>()));
  });

  test('stock.json не тієї форми дає FormatException', () async {
    await File('${temp.path}/stock.json').writeAsString('{"sku":"TEA-1"}');
    final store = StockStore(temp.path);
    expect(store.loadAll, throwsFormatException);
  });

  test('list на битому stock.json завершується кодом 1', () async {
    await File('${temp.path}/stock.json').writeAsString('{"sku":"TEA-1"}');
    final err = StringBuffer();
    final code = await ShopCli(error: err).run(['--file', temp.path, 'list']);
    expect(code, 1);
    expect(err.toString(), contains('stock.json'));
  });

  test('import-lines без файлу завершується кодом 1', () async {
    final err = StringBuffer();
    final code = await ShopCli(error: err).run([
      '--file',
      temp.path,
      'import-lines',
      '--path',
      '${temp.path}/немає.txt',
    ]);
    expect(code, 1);
    expect(err.toString(), contains('файл недоступний'));
  });

  test('import-api закриває клієнт у finally', () async {
    final client = _ScriptedClient(
      http.Response.bytes(
        utf8.encode(
          jsonEncode({
            'products': [
              {
                'id': 7,
                'title': 'Цукор',
                'category': 'крупи',
                'stock': 4,
                'price': 28,
              },
            ],
          }),
        ),
        200,
        headers: {'content-type': 'application/json; charset=utf-8'},
      ),
    );
    final out = StringBuffer();
    final code = await ShopCli(
      openClient: () => client,
      output: out,
    ).run(['--file', temp.path, 'import-api']);
    expect(code, 0);
    expect(client.closed, isTrue);
    expect(out.toString(), contains('з каталогу додано 1'));
  });

  test('тайм-аут import-api дає код 2 і теж закриває клієнт', () async {
    final client = _SlowClient();
    final err = StringBuffer();
    final code = await ShopCli(
      openClient: () => client,
      catalogTimeout: const Duration(milliseconds: 20),
      error: err,
    ).run(['--file', temp.path, 'import-api']);
    expect(code, 2);
    expect(client.closed, isTrue);
    expect(err.toString(), contains('не вклався в час'));
  });

  group('HTTP', () {
    test('GET /items фільтрує категорію', () async {
      final store = StockStore(temp.path);
      await store.add(sample());
      final response = await _call(
        store,
        Request('GET', Uri.parse('http://localhost/items?category=напої')),
      );
      expect(response.statusCode, 200);
      expect(response.headers['content-type'], contains('utf-8'));
      final body = jsonDecode(await response.readAsString()) as List<Object?>;
      expect(body, hasLength(1));
    });

    test('GET відсутнього артикула дає 404', () async {
      final response = await _call(
        StockStore(temp.path),
        Request('GET', Uri.parse('http://localhost/items/NONE')),
      );
      expect(response.statusCode, 404);
    });

    test('POST з битим JSON дає 400', () async {
      final response = await _call(
        StockStore(temp.path),
        Request(
          'POST',
          Uri.parse('http://localhost/items'),
          body: 'не json',
        ),
      );
      expect(response.statusCode, 400);
    });

    test('POST створює товар і повтор дає 409', () async {
      final store = StockStore(temp.path);
      final body = jsonEncode(sample().toJson());
      final created = await _call(
        store,
        Request('POST', Uri.parse('http://localhost/items'), body: body),
      );
      expect(created.statusCode, 201);
      final again = await _call(
        store,
        Request('POST', Uri.parse('http://localhost/items'), body: body),
      );
      expect(again.statusCode, 409);
    });

    test('журнал бачить код відповіді', () async {
      final lines = <String>[];
      final handler = buildHandler(StockStore(temp.path), log: lines.add);
      await handler(Request('GET', Uri.parse('http://localhost/items/NONE')));
      expect(lines.single, 'GET /items/NONE 404');
    });
  });
}

Future<Response> _call(StockStore store, Request request) async {
  return buildHandler(store)(request);
}

class _ScriptedClient extends http.BaseClient {
  _ScriptedClient(this.response, {this.error});

  final http.Response? response;
  final Object? error;
  int calls = 0;
  bool closed = false;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    calls++;
    final failure = error;
    if (failure != null) {
      throw failure;
    }
    final body = response;
    if (body == null) {
      throw StateError('скрипт не дав ні відповіді, ні помилки');
    }
    return http.StreamedResponse(
      Stream<List<int>>.value(body.bodyBytes),
      body.statusCode,
      headers: body.headers,
    );
  }

  @override
  void close() {
    closed = true;
  }
}

class _SlowClient extends http.BaseClient {
  bool closed = false;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    await Future<void>.delayed(const Duration(milliseconds: 80));
    return http.StreamedResponse(const Stream<List<int>>.empty(), 200);
  }

  @override
  void close() {
    closed = true;
  }
}
