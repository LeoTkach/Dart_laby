/// Запис товару після успішного розбору рядка.
typedef StockItem = ({
  String sku,
  String name,
  String category,
  int quantity,
  double price,
  DateTime suppliedOn,
});

/// Результат розбору. Рівно одне з полів заповнене.
typedef ParseResult = ({StockItem? item, String? error});

/// Скільки полів має рядок поставки.
const fieldCount = 6;

/// Роздільник полів у вхідному рядку.
const fieldSeparator = '|';

/// Найменша допустима кількість на складі.
const minQuantity = 0;

/// Найменша допустима ціна. Нуль уже вважається помилкою обліку.
const minPrice = 0.01;

/// Найбільша ціна, вище якої рядок схожий на зіпсований імпорт.
const maxPrice = 100000.0;

/// Дата, відносно якої рахується вік постачання у звіті.
final reportDay = DateTime.utc(2026, 12, 24);

/// Шаблон артикула. Іменовані групи лишають зрозумілим, що саме перевіряється.
final skuPattern = RegExp(r'^(?<code>[A-Z]{2,8})-(?<num>\d{1,4})$');

/// Вхідні рядки. Три останні зіпсовані навмисно.
const rawLines = <String>[
  'TEA-1|Чай чорний|напої|24|45.50|2026-11-02',
  'MILK-2|Молоко 2.5%|напої|8|32.00|2026-12-18',
  'COF-3|Кава зернова|напої|15|210.00|2026-10-11',
  'JUC-4|Сік яблучний|напої|3|41.90|2026-12-01',
  'RICE-1|Рис круглий|крупи|40|36.40|2026-09-20',
  'BUCK-2|Гречка|крупи|18|48.00|2026-11-28',
  'OAT-3|Вівсянка|крупи|0|29.50|2026-08-14',
  'SUG-4|Цукор|крупи|55|27.80|2026-12-10',
  'SOAP-1|Мило господарське|побут|12|18.00|2026-07-03',
  'DET-2|Пральний порошок|побут|6|156.00|2026-12-05',
  'SPG-3|Губки кухонні|побут|30|22.40|2026-11-16',
  'BRD-1|Хліб білий|випічка|10|24.00|2026-12-23',
  'BUN-2|Булочка з маком|випічка|4|16.50|2026-12-22',
  'APE-3|Печиво вівсяне|випічка|21|39.90|2026-12-08',
  'WAT-5|Вода негазована|напої|60|14.20|2026-12-15',
  'TEA-1|Чай без кількості|напої|45.50|2026-11-02',
  'MILK-9|Молоко|напої|два|32.00|2026-12-18',
  'RICE-8|Рис|крупи|8|36.40|32.13.2026',
];

/// Розбирає рядок [line] у запис товару.
///
/// Повертає помилку, якщо рядок не відповідає формату. Виняток тут не кидається,
/// бо зіпсований рядок у вхідному списку є очікуваним випадком.
ParseResult parseLine(String line) {
  final parts = line.split(fieldSeparator);
  if (parts.length != fieldCount) {
    return (
      item: null,
      error: 'у рядку має бути $fieldCount полів, є ${parts.length}',
    );
  }

  final sku = parts[0].trim();
  final name = parts[1].trim();
  final category = parts[2].trim();
  if (sku.isEmpty || name.isEmpty || category.isEmpty) {
    return (item: null, error: 'артикул, назва або категорія порожні');
  }
  if (!skuPattern.hasMatch(sku)) {
    return (item: null, error: 'артикул $sku не збігається з шаблоном CODE-12');
  }

  final quantity = int.tryParse(parts[3].trim());
  if (quantity == null) {
    return (item: null, error: 'кількість «${parts[3]}» не є цілим числом');
  }
  final price = double.tryParse(parts[4].trim());
  if (price == null) {
    return (item: null, error: 'ціна «${parts[4]}» не є числом');
  }
  final suppliedOn = DateTime.tryParse(parts[5].trim());
  if (suppliedOn == null) {
    return (item: null, error: 'дата «${parts[5]}» не розібралась');
  }

  return (
    item: (
      sku: sku,
      name: name,
      category: category,
      quantity: quantity,
      price: price,
      suppliedOn: suppliedOn,
    ),
    error: null,
  );
}

/// Перевіряє діапазони вже розібраного запису [item].
///
/// Повертає перелік порушень. Порожній список означає, що запис можна брати в облік.
List<String> validateItem(StockItem item, {DateTime? asOf}) {
  final day = asOf ?? reportDay;
  final problems = <String>[];
  if (item.quantity < minQuantity) {
    problems.add('кількість ${item.quantity} менша за $minQuantity');
  }
  if (item.price < minPrice || item.price > maxPrice) {
    problems.add('ціна ${item.price} поза межами $minPrice..$maxPrice');
  }
  if (item.suppliedOn.isAfter(day)) {
    problems.add('дата постачання пізніша за день звіту');
  }
  if (item.name.length < 2) {
    problems.add('назва коротша за два символи');
  }
  return problems;
}

/// Вартість залишку одного товару.
double stockValue(StockItem item) => item.quantity * item.price;

/// Вік постачання в днях на дату [asOf].
int supplyAgeDays(StockItem item, {DateTime? asOf}) {
  final day = asOf ?? reportDay;
  return day.difference(item.suppliedOn).inDays;
}

/// Ховає номер в артикулі, лишаючи літерний код.
String maskSku(String sku) {
  return sku.replaceAllMapped(skuPattern, (match) {
    final named = match is RegExpMatch ? match.namedGroup('code') : null;
    return '${named ?? sku}-****';
  });
}

/// Фабрика предиката. Замикання захоплює [minQty] і живе, доки живе повернена функція.
bool Function(StockItem) atLeast(int minQty) {
  return (item) => item.quantity >= minQty;
}

/// Лічильник оброблених рядків. Замикання захоплює змінну count.
int Function() processedCounter() {
  var count = 0;
  return () {
    count += 1;
    return count;
  };
}

/// Залишає товари з кількістю не меншою за [minQty].
List<StockItem> filterByQuantity(List<StockItem> items, {int minQty = 1}) {
  return items.where(atLeast(minQty)).toList();
}

/// Перетворює товари на рядки вартості залишку.
List<String> valueLines(List<StockItem> items) {
  return items
      .map((item) => '${item.sku} ${stockValue(item).toStringAsFixed(2)}')
      .toList();
}

/// Сума вартості залишків.
double totalValue(List<StockItem> items) {
  return items.fold<double>(0, (sum, item) => sum + stockValue(item));
}

/// Середня ціна. Для порожнього списку повертає 0.
double averagePrice(List<StockItem> items) {
  if (items.isEmpty) {
    return 0;
  }
  final sum = items.fold<double>(0, (acc, item) => acc + item.price);
  return sum / items.length;
}

/// Найдорожчий товар. Порожній список дає null.
StockItem? mostExpensive(List<StockItem> items) {
  if (items.isEmpty) {
    return null;
  }
  return items.reduce((best, item) => item.price > best.price ? item : best);
}

/// Групує товари за категорією.
Map<String, List<StockItem>> groupByCategory(List<StockItem> items) {
  return items.fold<Map<String, List<StockItem>>>({}, (groups, item) {
    groups.putIfAbsent(item.category, () => <StockItem>[]).add(item);
    return groups;
  });
}

/// Сума вартості залишків у кожній категорії.
Map<String, double> valueByCategory(Map<String, List<StockItem>> groups) {
  return groups.map((category, items) => MapEntry(category, totalValue(items)));
}

/// Сортує за ціною. [ascending] перемикає напрям.
List<StockItem> sortByPrice(List<StockItem> items, {bool ascending = false}) {
  final copy = [...items];
  copy.sort((a, b) {
    final order = a.price.compareTo(b.price);
    return ascending ? order : -order;
  });
  return copy;
}

/// Сортує за кількістю. [ascending] перемикає напрям.
List<StockItem> sortByQuantity(List<StockItem> items, {bool ascending = true}) {
  final copy = [...items];
  copy.sort((a, b) {
    final order = a.quantity.compareTo(b.quantity);
    return ascending ? order : -order;
  });
  return copy;
}

/// Шукає товар за артикулом. Якщо немає, повертає null.
StockItem? findBySku(List<StockItem> items, String sku) {
  return items.where((item) => item.sku == sku).firstOrNull;
}

/// Текстовий звіт за списком [items].
String buildReport(
  List<StockItem> items, {
  int topCount = 5,
  bool ascending = false,
  String separator = ' | ',
  DateTime? asOf,
}) {
  final day = asOf ?? reportDay;
  final ranked = sortByPrice(items, ascending: ascending).take(topCount);
  final buffer = StringBuffer()
    ..writeln('Складські залишки на ${day.toIso8601String().split('T').first}')
    ..writeln(
      'Позицій ${items.length}, вартість ${totalValue(items).toStringAsFixed(2)} грн',
    )
    ..writeln('Середня ціна ${averagePrice(items).toStringAsFixed(2)} грн')
    ..writeln('Перші $topCount за ціною');

  for (final item in ranked) {
    buffer.writeln(
      [
        maskSku(item.sku),
        item.name,
        item.category,
        '${item.quantity} шт',
        '${item.price.toStringAsFixed(2)} грн',
        '${supplyAgeDays(item, asOf: day)} дн',
      ].join(separator),
    );
  }

  buffer.writeln('За категоріями');
  final grouped = valueByCategory(groupByCategory(items));
  final categories = grouped.keys.toList()..sort();
  for (final category in categories) {
    final value = grouped[category];
    if (value == null) {
      continue;
    }
    buffer.writeln('$category$separator${value.toStringAsFixed(2)} грн');
  }
  return buffer.toString();
}
