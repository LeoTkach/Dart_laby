/// Категорія товару з порогом повторного замовлення.
enum ProductCategory {
  /// Напої.
  drinks('напої', 5),

  /// Крупи.
  grains('крупи', 8),

  /// Побутова хімія.
  household('побут', 4),

  /// Випічка.
  bakery('випічка', 6);

  /// Зберігає підпис у файлі і поріг залишку.
  const ProductCategory(this.label, this.reorderBelow);

  /// Назва категорії у вхідних рядках.
  final String label;

  /// Нижче цього залишку товар треба замовляти.
  final int reorderBelow;

  /// Чи час замовляти при залишку [quantity].
  bool needsReorder(int quantity) => quantity < reorderBelow;

  /// Шукає категорію за підписом. Невідомий підпис дає null.
  static ProductCategory? tryParse(String label) {
    for (final value in values) {
      if (value.label == label) {
        return value;
      }
    }
    return null;
  }
}
