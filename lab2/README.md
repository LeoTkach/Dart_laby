# shop_stock, лабораторна робота 2

Та сама предметна область, що в лабораторній роботі 1. Товар тепер клас, а не запис.

## Запуск

```bash
dart pub get
dart run bin/shop_stock.dart
dart analyze
dart fix --dry-run
```

## Рішення

`StockItem` незмінний. Поля задає первинний конструктор Dart 3.13. Порівняно з генеративним конструктором зникли окремі оголошення `final` і список ініціалізації. Поведінка полів та сама.

`StockItem.fromCsv` замінює функцію розбору. `StockItem.cached` повертає вже створений об'єкт з тим самим артикулом. `StockItem.parseOrEmpty` при битому рядку повертає `StockItem.empty`.

`==` і `hashCode` перевизначені разом. Два однакові товари в `Set` дають розмір 1. Без `hashCode` аналізатор пише `hash_and_equals`, а `Set` лишає два елементи, бо шукає кошик за хешем.

Рівень полиці це `sealed class StockLevel` з підтипами `EmptyLevel`, `LowLevel` і `EnoughLevel`. `describeLevel` розбирає їх через `switch` без `default`. Четвертий підтип `OverstockLevel` одразу дає помилку `non_exhaustive_switch_expression`.

Домішка `Labeled` обмежена `on Identifiable`. Її підмішано до `StockItem` і `Delivery`. Спільного предка з поведінкою друку в цих класів немає, тож успадкування тут зайве. `on` пускає домішку лише на `Identifiable` і відкриває їй поле `id`.

Розширення `SkuText` додає рядку перевірку артикула і маску номера.

`Repository<T extends Identifiable>` зберігає сутності за `id`. Обмеження дозволяє викликати `item.id` всередині сховища. Без нього `T` був би просто `Object`.

`ProductCategory` це перелічення з підписом, порогом замовлення і методом `needsReorder`.

`parseCsv` повертає запис `({item, error})`. Викликач розбирає його на два поля.

`shelfNote` зіставляє товар зі зразком і охоронцем `when`.

## Залежності

Під час виконання сторонніх пакетів немає. `lints` потрібен аналізатору.

Оператора `!`, ключового слова `late` і типу `dynamic` у коді немає.

`dart fix --dry-run` нічого не запропонував.

Репозиторій https://github.com/LeoTkach/Dart_laby, каталог lab2.
