import 'category.dart';
import 'identifiable.dart';
import 'stock_level.dart';

/// Скільки полів має рядок поставки.
const fieldCount = 6;

/// Роздільник полів.
const fieldSeparator = '|';

/// Найменша ціна, яку ще можна взяти в облік.
const minPrice = 0.01;

/// Шаблон артикула з іменованими групами.
final skuPattern = RegExp(r'^(?<code>[A-Z]{2,8})-(?<num>\d{1,4})$');

/// Товар на складі. Поля задає первинний конструктор.
class StockItem({
  /// Артикул. У сховищі він єдиний.
  required final String sku,

  /// Назва товару.
  required final String name,

  /// Категорія, як вона записана у вхідному рядку.
  required final String category,

  /// Кількість на складі.
  required final int quantity,

  /// Ціна за одиницю в гривнях.
  required final double price,

  /// Дата останнього постачання.
  required final DateTime suppliedOn,
}) extends Identifiable with Labeled {
  static final Map<(String, String, String, int, double, DateTime), StockItem>
  _cache = {};

  /// Порожній товар, коли рядок не вдалося розібрати.
  static final empty = StockItem(
    sku: 'NONE-0',
    name: 'немає',
    category: 'немає',
    quantity: 0,
    price: minPrice,
    suppliedOn: DateTime.utc(1970),
  );

  /// Ключ у сховищі збігається з артикулом.
  @override
  String get id => sku;

  /// Вартість залишку.
  double get stockValue => quantity * price;

  /// Рівень полиці для цього залишку.
  StockLevel get level => levelOf(quantity);

  /// Категорія з перелічення, якщо підпис відомий.
  ProductCategory? get knownCategory => ProductCategory.tryParse(category);

  /// Розбирає рядок CSV. Битий рядок дає [FormatException].
  factory StockItem.fromCsv(String line) {
    final (:item, :error) = parseCsv(line);
    if (item == null) {
      throw FormatException(error ?? 'битий рядок', line);
    }
    return item;
  }

  /// Повертає вже створений товар з тими самими полями або кладе новий у кеш.
  factory StockItem.cached({
    required String sku,
    required String name,
    required String category,
    required int quantity,
    required double price,
    required DateTime suppliedOn,
  }) {
    final key = (sku, name, category, quantity, price, suppliedOn);
    return _cache.putIfAbsent(
      key,
      () => StockItem(
        sku: sku,
        name: name,
        category: category,
        quantity: quantity,
        price: price,
        suppliedOn: suppliedOn,
      ),
    );
  }

  /// Розбирає рядок і при помилці повертає [empty].
  factory StockItem.parseOrEmpty(String line) {
    final (:item, error: _) = parseCsv(line);
    return item ?? empty;
  }

  @override
  bool operator ==(Object other) {
    return other is StockItem &&
        other.sku == sku &&
        other.name == name &&
        other.category == category &&
        other.quantity == quantity &&
        other.price == price &&
        other.suppliedOn == suppliedOn;
  }

  @override
  int get hashCode =>
      Object.hash(sku, name, category, quantity, price, suppliedOn);

  @override
  String toString() {
    final date = suppliedOn.toIso8601String().split('T').first;
    return '$sku  $name  $category  $quantity шт  ${price.toStringAsFixed(2)} грн  $date';
  }
}

/// Поставка одного артикула. Друга гілка, до якої підмішано [Labeled].
class Delivery({
  /// Номер поставки.
  @override required final String id,

  /// Артикул товару, який привезли.
  required final String sku,

  /// Скільки штук привезли.
  required final int quantity,
}) extends Identifiable with Labeled {
  @override
  String toString() => labeled('поставка');
}

/// Результат розбору рядка. Запис повертає і товар, і текст помилки.
typedef ParseOutcome = ({StockItem? item, String? error});

/// Розбирає рядок без винятку. Помилка лежить у полі error.
ParseOutcome parseCsv(String line) {
  final parts = line.split(fieldSeparator);
  if (parts.length != fieldCount) {
    return (item: null, error: 'у рядку має бути $fieldCount полів');
  }
  final sku = parts[0].trim();
  final name = parts[1].trim();
  final category = parts[2].trim();
  if (!sku.looksLikeSku) {
    return (item: null, error: 'артикул $sku не збігається з шаблоном');
  }
  final quantity = int.tryParse(parts[3].trim());
  final price = double.tryParse(parts[4].trim());
  final suppliedOn = DateTime.tryParse(parts[5].trim());
  if (quantity == null || price == null || suppliedOn == null) {
    return (item: null, error: 'кількість, ціна або дата не розібрались');
  }
  if (quantity < 0 || price < minPrice) {
    return (item: null, error: 'кількість або ціна поза діапазоном');
  }
  return (
    item: StockItem(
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

/// Підказка полиці через зіставлення зі зразком і охоронець when.
String shelfNote(StockItem item) {
  return switch (item) {
    StockItem(:final quantity) when quantity == 0 => 'зняти з вітрини',
    StockItem(:final quantity, :final category)
        when quantity < 5 && category == 'випічка' =>
      'спекти ще сьогодні',
    StockItem(:final quantity) when quantity < 10 => 'замовити',
    _ => 'залишок нормальний',
  };
}

/// Перевірка артикула і маска номера на рядку.
extension SkuText on String {
  /// Чи рядок схожий на артикул CODE-12.
  bool get looksLikeSku => skuPattern.hasMatch(this);

  /// Артикул із захованим номером.
  String get maskedSku {
    return replaceAllMapped(skuPattern, (match) {
      final named = match is RegExpMatch ? match.namedGroup('code') : null;
      return '${named ?? this}-****';
    });
  }
}
