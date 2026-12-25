import 'dart:async';
import 'dart:io';

import 'package:args/args.dart';
import 'package:http/http.dart' as http;

import 'catalog_client.dart';
import 'stock_item.dart';
import 'stock_store.dart';

/// Розбір аргументів і виконання команд. Повертає код завершення, сам не виходить.
class ShopCli {
  /// [source] підміняється в тестах. Без нього команда import-api ходить у DummyJSON.
  /// [openClient] теж підміняється в тестах. Бойовий запуск створює `http.Client`.
  ShopCli({
    this.source,
    http.Client Function()? openClient,
    this.catalogTimeout = DummyJsonCatalog.defaultTimeout,
    StringSink? output,
    StringSink? error,
  })  : openClient = openClient ?? http.Client.new,
        output = output ?? stdout,
        error = error ?? stderr;

  /// Зовнішній каталог. `null` означає живий DummyJSON.
  final ProductSource? source;

  /// Фабрика клієнта для живого запиту. Клієнт закриває сама команда.
  final http.Client Function() openClient;

  /// Ліміт очікування DummyJSON. У тестах його можна зменшити.
  final Duration catalogTimeout;

  /// Звичайний вивід.
  final StringSink output;

  /// Помилки. У бойовому запуску це stderr.
  final StringSink error;

  /// Виконує [args] і повертає код завершення.
  Future<int> run(List<String> args) async {
    final parser = _parser();
    ArgResults results;
    try {
      results = parser.parse(args);
    } on FormatException catch (failure) {
      error.writeln(failure.message);
      error.writeln(parser.usage);
      return 64;
    }

    final command = results.command;
    if (results['help'] == true || command == null) {
      output.writeln(_help(parser));
      return 0;
    }

    final directory = results['file'] as String;
    final store = StockStore(directory);
    try {
      switch (command.name) {
        case 'list':
          return await _list(store, command);
        case 'add':
          return await _add(store, command);
        case 'import-lines':
          return await _importLines(store, command);
        case 'import-api':
          return await _importApi(store);
        default:
          error.writeln('невідома команда');
          return 64;
      }
    } on FormatException catch (failure) {
      error.writeln(failure.message);
      return 1;
    } on FileSystemException catch (failure) {
      error.writeln('файл недоступний: ${failure.path ?? failure.message}');
      return 1;
    } on StateError catch (failure) {
      error.writeln(failure.message);
      return 1;
    } on TimeoutException catch (failure) {
      error.writeln('запит не вклався в час: ${failure.message ?? 'timeout'}');
      return 2;
    } on SocketException catch (failure) {
      error.writeln('немає зʼєднання: ${failure.message}');
      return 2;
    } on http.ClientException catch (failure) {
      error.writeln('немає зʼєднання: ${failure.message}');
      return 2;
    } on HttpStatusException catch (failure) {
      error.writeln('сервер відповів ${failure.statusCode}');
      return 3;
    }
  }

  Future<int> _list(StockStore store, ArgResults command) async {
    final minRaw = command['min-qty'] as String?;
    final minQuantity = minRaw == null ? null : int.tryParse(minRaw);
    if (minRaw != null && minQuantity == null) {
      error.writeln('min-qty має бути цілим числом');
      return 64;
    }
    final items = await store.filter(
      category: command['category'] as String?,
      minQuantity: minQuantity,
    );
    if (items.isEmpty) {
      output.writeln('нічого не знайдено');
      return 0;
    }
    for (final item in items) {
      output.writeln(item.toString());
    }
    return 0;
  }

  Future<int> _add(StockStore store, ArgResults command) async {
    final quantity = int.tryParse(command['qty'] as String);
    final price = double.tryParse(command['price'] as String);
    if (quantity == null || price == null) {
      error.writeln('qty і price мають бути числами');
      return 64;
    }
    await store.add(
      StockItem(
        sku: command['sku'] as String,
        name: command['name'] as String,
        category: command['category'] as String,
        quantity: quantity,
        price: price,
        suppliedOn: DateTime.parse(command['supplied'] as String),
      ),
    );
    output.writeln('додано ${command['sku']}');
    return 0;
  }

  Future<int> _importLines(StockStore store, ArgResults command) async {
    final path = command['path'] as String;
    final items = await readDeliveryLines(path);
    for (final item in items) {
      await store.add(item);
    }
    output.writeln('прочитано ${items.length} рядків');
    return 0;
  }

  Future<int> _importApi(StockStore store) async {
    final injected = source;
    if (injected != null) {
      return _storeImported(store, await injected.fetch());
    }
    final client = openClient();
    try {
      final items =
          await DummyJsonCatalog(client, timeout: catalogTimeout).fetch();
      return await _storeImported(store, items);
    } finally {
      client.close();
    }
  }

  Future<int> _storeImported(StockStore store, List<StockItem> items) async {
    var added = 0;
    for (final item in items) {
      if (await store.findBySku(item.sku) != null) {
        continue;
      }
      await store.add(item);
      added++;
    }
    output.writeln('з каталогу додано $added');
    return 0;
  }
}

ArgParser _parser() {
  final list = ArgParser()
    ..addOption('category', help: 'лише ця категорія')
    ..addOption('min-qty', help: 'кількість не менша за це число');
  final add = ArgParser()
    ..addOption('sku', mandatory: true, help: 'артикул')
    ..addOption('name', mandatory: true, help: 'назва')
    ..addOption('category', mandatory: true, help: 'категорія')
    ..addOption('qty', mandatory: true, help: 'кількість')
    ..addOption('price', mandatory: true, help: 'ціна')
    ..addOption('supplied',
        mandatory: true, help: 'дата постачання, рррр-мм-дд');
  final lines = ArgParser()
    ..addOption('path', mandatory: true, help: 'текстовий файл поставок');
  return ArgParser()
    ..addFlag('help', abbr: 'h', negatable: false, help: 'довідка')
    ..addOption('file',
        abbr: 'f', defaultsTo: 'data', help: 'каталог JSON-файлу')
    ..addCommand('list', list)
    ..addCommand('add', add)
    ..addCommand('import-lines', lines)
    ..addCommand('import-api', ArgParser());
}

String _help(ArgParser parser) {
  return 'shop_stock: склад крамниці\n'
      'Команди: list, add, import-lines, import-api\n'
      '${parser.usage}';
}
