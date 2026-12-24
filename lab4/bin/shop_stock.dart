import 'dart:io';

import 'package:shop_stock/shop_stock.dart';

/// Точка входу консолі. Логіка лежить у lib, тут лише код завершення.
Future<void> main(List<String> args) async {
  exitCode = await ShopCli().run(args);
}
