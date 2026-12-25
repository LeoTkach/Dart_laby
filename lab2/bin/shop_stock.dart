import 'dart:io';

import 'package:shop_stock/shop_stock.dart';
import 'package:shop_stock/input.dart';

/// Точка входу. Збирає об'єкти, кладе їх у сховище і друкує рівні полиць.
void main() {
  final repo = Repository<StockItem>();
  final rejected = <String>[];

  for (final line in rawLines) {
    final (:item, :error) = parseCsv(line);
    if (item == null) {
      rejected.add(error ?? 'битий рядок');
      continue;
    }
    repo.add(item);
  }

  stdout.writeln('У сховищі ${repo.length}, відхилено ${rejected.length}');
  for (final reason in rejected) {
    stdout.writeln(reason);
  }

  final tea = repo.findById('TEA-1');
  if (tea != null) {
    stdout.writeln('${tea.labeled('товар')} ${tea.sku.maskedSku}');
    stdout.writeln(shelfNote(tea));
    stdout.writeln(describeLevel(tea.level));
  }

  final drinks = repo.where((item) => item.category == 'напої');
  stdout.writeln('Напоїв ${drinks.length}');

  for (final item in repo.all) {
    stdout.writeln(
      '${item.sku} ${describeLevel(item.level)} | ${shelfNote(item)}',
    );
  }

  final first = StockItem.cached(
    sku: 'TEA-1',
    name: 'Чай чорний',
    category: 'напої',
    quantity: 24,
    price: 45.5,
    suppliedOn: DateTime.utc(2026, 11, 2),
  );
  final sameAgain = StockItem.cached(
    sku: 'TEA-1',
    name: 'Чай чорний',
    category: 'напої',
    quantity: 24,
    price: 45.5,
    suppliedOn: DateTime.utc(2026, 11, 2),
  );
  final other = StockItem.cached(
    sku: 'TEA-1',
    name: 'інша назва',
    category: 'напої',
    quantity: 1,
    price: 1,
    suppliedOn: DateTime.utc(2026, 1, 1),
  );
  stdout.writeln('Кеш з тими самими полями ${identical(first, sameAgain)}');
  stdout.writeln('Кеш з іншою назвою і кількістю ${identical(first, other)}');

  final sameA = StockItem.fromCsv('TEA-1|Чай чорний|напої|24|45.50|2026-11-02');
  final sameB = StockItem.fromCsv('TEA-1|Чай чорний|напої|24|45.50|2026-11-02');
  final bag = {sameA, sameB};
  stdout.writeln('Розмір Set з двох однакових товарів ${bag.length}');

  final delivery = Delivery(id: 'DL-1', sku: 'TEA-1', quantity: 6);
  stdout.writeln(delivery.labeled('поставка'));

  final empty = StockItem.parseOrEmpty('битий');
  stdout.writeln('Замість битого рядка ${empty.sku}');
}
