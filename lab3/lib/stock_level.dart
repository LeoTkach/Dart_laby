/// Рівень залишку на полиці. Новий підтип ламає switch без default.
sealed class StockLevel {
  /// Короткий підпис для звіту.
  String get title;

  /// Скільки штук варто довезти.
  int reorderAmount();
}

/// На полиці нічого немає.
final class EmptyLevel extends StockLevel {
  @override
  String get title => 'порожньо';

  @override
  int reorderAmount() => 20;
}

/// Залишок є, але нижче порога.
final class LowLevel extends StockLevel {
  /// [quantity] це поточний залишок.
  LowLevel(this.quantity);

  /// Поточна кількість.
  final int quantity;

  @override
  String get title => 'мало';

  @override
  int reorderAmount() => 12 - quantity;
}

/// Залишку вистачає.
final class EnoughLevel extends StockLevel {
  /// [quantity] це поточний залишок.
  EnoughLevel(this.quantity);

  /// Поточна кількість.
  final int quantity;

  @override
  String get title => 'вистачає';

  @override
  int reorderAmount() => 0;
}

/// Будує рівень за кількістю [quantity].
StockLevel levelOf(int quantity) {
  if (quantity <= 0) {
    return EmptyLevel();
  }
  if (quantity < 10) {
    return LowLevel(quantity);
  }
  return EnoughLevel(quantity);
}

/// Текст за підтипом. Гілки default немає, компілятор перевіряє вичерпність.
String describeLevel(StockLevel level) {
  return switch (level) {
    EmptyLevel() => 'полиця порожня, довезти ${level.reorderAmount()}',
    LowLevel(:final quantity) => 'мало, лишилось $quantity',
    EnoughLevel(:final quantity) => 'вистачає, на полиці $quantity',
  };
}
