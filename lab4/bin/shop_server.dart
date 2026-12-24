import 'dart:io';

import 'package:shelf/shelf_io.dart' as io;

import 'package:shop_stock/shop_stock.dart';

/// Точка входу HTTP-сервісу. Обробники зібрані в [buildHandler].
Future<void> main(List<String> args) async {
  final directory = args.isEmpty ? 'data' : args.first;
  final handler = buildHandler(StockStore(directory), log: stderr.writeln);
  final server = await io.serve(handler, InternetAddress.loopbackIPv4, 8080);
  stdout.writeln('http://${server.address.host}:${server.port}');
}
