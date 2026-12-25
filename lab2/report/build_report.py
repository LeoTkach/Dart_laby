#!/usr/bin/env python3
"""Звіт ЛР2 «Програмування мовою Dart»."""

from pathlib import Path

from zvit import ReviewerInfo, StudentInfo, TitlePageConfig, ZvitBuilder, add_title_page, convert_docx_to_pdf

HERE = Path(__file__).resolve().parent
ROOT = HERE.parent
FIG = HERE / "figures"
OUT = HERE / "Dart-shop_stock-Ткач Л-лб2.docx"

b = ZvitBuilder()


def p(text, **kw):
    b.add_paragraph(text, **kw)


def fig(name, caption):
    b.add_figure(FIG / name, caption)


def code(path, start, end):
    lines = (ROOT / path).read_text(encoding="utf-8").splitlines()
    b.add_code("\n".join(lines[start - 1:end]))


add_title_page(b, TitlePageConfig(
    report_kind="з лабораторної роботи №2",
    discipline="з дисципліни «Програмування мовою Dart»",
    student=StudentInfo("ПЗПІ-23-5", "Ткач Л. Я."),
    reviewer=ReviewerInfo("Баличев М. Д."),
))
b.start_body()

b.add_heading("1 ОБ'ЄКТНО-ОРІЄНТОВАНА МОДЕЛЬ ПРЕДМЕТНОЇ ОБЛАСТІ")
b.add_heading("1.1 Мета роботи", level=2)
p("Отримати навички проєктування об'єктно-орієнтованої моделі предметної області засобами мови Dart. "
  "Класи і конструктори, ієрархія типів, домішки, методи розширення, узагальнення, записи і зіставлення зі зразком.")

b.add_heading("1.2 Завдання за варіантом", level=2)
p("Варіант той самий, що в лабораторній роботі 1. Складські залишки крамниці, номер 5. "
  "Вхідні рядки ті самі 18, три з них зіпсовані. Розбір і агрегація лишились, але працюють уже з об'єктами.")
p("Порівняно з першою роботою запис товару став класом. З'явились сховище, рівень полиці, категорія як перелічення "
  "і окрема сутність поставки. Функції більше не тягають шість полів окремими іменами запису.")

b.add_heading("1.3 Клас товару і конструктори", level=2)
p("StockItem незмінний. Поля задає первинний конструктор. "
  "У генеративному варіанті ті самі поля довелось би оголосити окремо і повторити в списку параметрів. "
  "Первинний конструктор прибрав це повторення. Значення полів після створення як і раніше не змінюються.")
code("lib/stock_item.dart", 17, 38)
p("Іменований конструктор fromCsv замінює функцію розбору. "
  "Фабрика cached кладе товар у карту за всіма шістьма полями. "
  "Повторний виклик з тими самими полями повертає той самий об'єкт. "
  "Той самий артикул з іншою назвою чи кількістю дає новий об'єкт. "
  "Фабрика parseOrEmpty при битому рядку повертає StockItem.empty, а не кидає виняток.")
p("Обсяг запису класу після переходу на первинний конструктор став коротшим приблизно на десяток рядків. "
  "Геттери stockValue і level, розбір CSV і порівняння лишились на місці.")

b.add_heading("1.4 Рівність", level=2)
p("== порівнює всі шість полів. hashCode зібраний через Object.hash з тих самих полів. "
  "Два однакові товари в Set дали розмір 1.")
p("Після того як hashCode прибрали, аналізатор написав Missing a corresponding override of hashCode. "
  "Set тоді показав розмір 2, хоча a == b лишалось true. "
  "Set шукає кошик за хешем, а стандартний hashCode у двох окремих об'єктів різний.")

b.add_heading("1.5 Ієрархія рівнів полиці", level=2)
p("Рівень залишку подано запечатаним класом StockLevel. Підтипів три. "
  "EmptyLevel, LowLevel і EnoughLevel. У кожного свій reorderAmount, це поліморфний метод.")
code("lib/stock_level.dart", 60, 67)
p("describeLevel розбирає підтип через switch без default. "
  "Коли до ієрархії додали четвертий підтип OverstockLevel, компілятор зупинив збірку таким текстом.")
p("The type 'StockLevel' isn't exhaustively matched by the switch cases since it doesn't match "
  "the pattern 'OverstockLevel()'. Try adding a wildcard pattern or cases that match 'OverstockLevel()'.")
p("Після досліду четвертий підтип прибрано, у зданому коді знову три гілки.")

b.add_heading("1.6 Домішка, розширення, сховище", level=2)
p("Labeled обмежена on Identifiable і підмішана до StockItem та Delivery. "
  "Спільного предка з поведінкою короткого підпису в цих класів немає. "
  "Успадкування змусило б поставити поставку під товар або навпаки. Домішка додає лише друк мітки.")
p("on робить дві речі. Пускає домішку лише на Identifiable і відкриває їй поле id.")
p("Розширення SkuText додає рядку looksLikeSku і maskedSku. Перевірка артикула лишається біля рядка, "
  "а не розмазується по функціях розбору.")
p("Repository обмежений T extends Identifiable. Завдяки цьому сховище викликає item.id. "
  "Без обмеження T був би Object, і ключ довелось би передавати окремо.")
code("lib/repository.dart", 4, 20)

b.add_heading("1.7 Перелічення, запис, зразок", level=2)
p("ProductCategory має підпис, поріг повторного замовлення і метод needsReorder. "
  "tryParse шукає категорію за українською назвою з вхідного рядка.")
p("parseCsv повертає запис із двох полів, item та error. "
  "Викликач розбирає його деструктуризацією final (:item, :error) = parseCsv(line).")
code("bin/shop_stock.dart", 11, 19)
p("shelfNote зіставляє товар зі зразком. Охоронець when відрізняє нульовий залишок, коротку випічку і загальний поріг замовлення.")
code("lib/stock_item.dart", 176, 184)

b.add_heading("1.8 Результати", level=2)
p("dart analyze зауважень не дав. dart fix --dry-run нічого не запропонував. "
  "Програма поклала в сховище 15 товарів і відхилила 3 биті рядки. "
  "Кеш з тими самими полями повернув той самий об'єкт, з іншими полями вже новий. "
  "Set з двох однакових товарів має розмір 1.")
p("lints лежить у dev_dependencies. Альтернатива була б analyzer без набору правил.")
fig("analyze.png", "Рисунок 1.1 - Вивід dart analyze")
fig("fix.png", "Рисунок 1.2 - Вивід dart fix --dry-run")
fig("run.png", "Рисунок 1.3 - Сховище, рівні полиць і кеш")
p("Повний код лежить у репозиторії https://github.com/LeoTkach/Dart_laby, каталог lab2.")

b.add_heading("Висновки", level=2)
p("Модель складу переписана на класи. Товар незмінний, розбір став іменованим конструктором, "
  "кеш і порожнє значення стали фабриками. "
  "Запечатана ієрархія рівнів перевіряється switch без default. "
  "Домішка, розширення, узагальнене сховище, перелічення, запис і зіставлення зі зразком закривають пункти порядку виконання.")

b.add_heading("ПЕРЕЛІК ВИКОРИСТАНИХ ДЖЕРЕЛ")
p("1. Classes. URL: https://dart.dev/language/classes (дата звернення: 24.12.2026).")
p("2. Constructors. URL: https://dart.dev/language/constructors (дата звернення: 24.12.2026).")
p("3. Primary constructors. URL: https://dart.dev/language/primary-constructors (дата звернення: 24.12.2026).")
p("4. Mixins. URL: https://dart.dev/language/mixins (дата звернення: 24.12.2026).")
p("5. Extension methods. URL: https://dart.dev/language/extension-methods (дата звернення: 24.12.2026).")
p("6. Generics. URL: https://dart.dev/language/generics (дата звернення: 24.12.2026).")
p("7. Records. URL: https://dart.dev/language/records (дата звернення: 24.12.2026).")
p("8. Patterns. URL: https://dart.dev/language/patterns (дата звернення: 24.12.2026).")
p("9. Баличев М. Д. Методичні вказівки до лабораторних та практичних робіт з дисципліни "
  "«Програмування мовою Dart». Харків : ХНУРЕ, 2026.")

b.save(OUT)
print("Saved:", OUT)
print("Saved:", convert_docx_to_pdf(OUT))
