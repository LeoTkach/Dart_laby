/// Сутність, яку можна покласти в сховище за рядковим ключем.
abstract class Identifiable {
  /// Ключ у сховищі.
  String get id;
}

/// Коротка мітка для друку. Домішка, бо її потребують і товар, і поставка.
mixin Labeled on Identifiable {
  /// Рядок вигляду «тип ключ».
  String labeled(String kind) => '$kind $id';
}
