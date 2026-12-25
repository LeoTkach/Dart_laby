/// Товар на складі крамниці.
///
/// Поля задані варіантом 5: артикул, назва, категорія, кількість, ціна
/// і дата останнього постачання.
class StockItem {
  /// Створює товар із уже перевіреними полями.
  const StockItem({
    required this.sku,
    required this.name,
    required this.category,
    required this.quantity,
    required this.price,
    required this.suppliedOn,
  });

  /// Артикул. У сховищі він єдиний.
  final String sku;

  /// Назва товару.
  final String name;

  /// Категорія, за нею фільтрується перелік.
  final String category;

  /// Кількість на складі. Від'ємне значення не допускається.
  final int quantity;

  /// Ціна за одиницю в гривнях.
  final double price;

  /// Дата останнього постачання, без часу доби.
  final DateTime suppliedOn;

  /// Вартість залишку. Кількість помножена на ціну.
  double get stockValue => quantity * price;

  /// Рядок для консолі.
  @override
  String toString() {
    final date = suppliedOn.toIso8601String().split('T').first;
    return '$sku  $name  $category  $quantity шт  ${price.toStringAsFixed(2)} грн  $date';
  }

  /// JSON для файлу і для відповіді сервера.
  Map<String, Object?> toJson() {
    return {
      'sku': sku,
      'name': name,
      'category': category,
      'quantity': quantity,
      'price': price,
      'suppliedOn': suppliedOn.toIso8601String(),
    };
  }

  /// Збирає товар із карти JSON. Приведення типів явні.
  factory StockItem.fromJson(Map<String, Object?> json) {
    try {
      return StockItem(
        sku: json['sku'] as String,
        name: json['name'] as String,
        category: json['category'] as String,
        quantity: json['quantity'] as int,
        price: (json['price'] as num).toDouble(),
        suppliedOn: DateTime.parse(json['suppliedOn'] as String),
      );
    } on TypeError {
      throw const FormatException('поля товару мають хибний тип');
    }
  }

  /// Рядок поставки вигляду `артикул|назва|категорія|кількість|ціна|рррр-мм-дд`.
  factory StockItem.parseLine(String line) {
    final parts = line.split('|');
    if (parts.length != 6) {
      throw FormatException('у рядку поставки має бути 6 полів', line);
    }
    final quantity = int.tryParse(parts[3]);
    final price = double.tryParse(parts[4]);
    if (quantity == null || price == null) {
      throw FormatException('кількість або ціна не число', line);
    }
    return StockItem(
      sku: parts[0],
      name: parts[1],
      category: parts[2],
      quantity: quantity,
      price: price,
      suppliedOn: DateTime.parse(parts[5]),
    );
  }
}
