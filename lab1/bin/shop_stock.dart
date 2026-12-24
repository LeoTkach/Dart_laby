import 'dart:io';

import 'package:shop_stock/stock.dart';

/// Точка входу. Розбирає константний список рядків і друкує звіт.
void main() {
  final count = processedCounter();
  final accepted = <StockItem>[];
  final rejected = <String>[];

  for (final line in rawLines) {
    final parsed = parseLine(line);
    final seen = count();
    final item = parsed.item;
    if (item == null) {
      rejected.add('рядок $seen. ${parsed.error}');
      continue;
    }
    final problems = validateItem(item);
    if (problems.isNotEmpty) {
      rejected.add('рядок $seen, ${item.sku}. ${problems.join('; ')}');
      continue;
    }
    accepted.add(item);
  }

  stdout.writeln('Прийнято ${accepted.length}, відхилено ${rejected.length}');
  for (final reason in rejected) {
    stdout.writeln(reason);
  }

  final inStock = filterByQuantity(accepted, minQty: 1);
  stdout.writeln('У наявності ${inStock.length}');
  stdout.writeln(valueLines(inStock.take(3).toList()).join('\n'));

  final expensive = mostExpensive(inStock);
  if (expensive != null) {
    stdout.writeln(
      'Найдорожчий ${expensive.name}, ${expensive.price.toStringAsFixed(2)} грн',
    );
  }

  final tea = findBySku(accepted, 'TEA-1');
  stdout.writeln(tea == null ? 'TEA-1 немає' : 'Знайдено ${tea.name}');

  stdout.writeln('За кількістю, зростання');
  for (final item in sortByQuantity(inStock, ascending: true).take(3)) {
    stdout.writeln('${item.sku} ${item.quantity}');
  }

  stdout.write(
    buildReport(inStock, topCount: 5, ascending: false, separator: ' | '),
  );
}
