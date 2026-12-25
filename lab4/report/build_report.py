#!/usr/bin/env python3
"""Звіт ЛР4 «Програмування мовою Dart»."""

from pathlib import Path

from zvit import ReviewerInfo, StudentInfo, TitlePageConfig, ZvitBuilder, add_title_page, convert_docx_to_pdf

HERE = Path(__file__).resolve().parent
ROOT = HERE.parent
FIG = HERE / "figures"
OUT = HERE / "Dart-shop_stock-Ткач Л-лб4.docx"

b = ZvitBuilder()


def p(text, **kw):
    b.add_paragraph(text, **kw)


def fig(name, caption):
    b.add_figure(FIG / name, caption)


def code(path, start, end):
    lines = (ROOT / path).read_text(encoding="utf-8").splitlines()
    b.add_code("\n".join(lines[start - 1:end]))


add_title_page(b, TitlePageConfig(
    report_kind="з лабораторної роботи №4",
    discipline="з дисципліни «Програмування мовою Dart»",
    student=StudentInfo("ПЗПІ-23-5", "Ткач Л. Я."),
    reviewer=ReviewerInfo("Баличев М. Д."),
))
b.start_body()

b.add_heading("1 МОДУЛЬНИЙ ЗАСТОСУНОК: ФАЙЛИ, МЕРЕЖА, ТЕСТУВАННЯ, HTTP-СЕРВІС")
b.add_heading("1.1 Мета роботи", level=2)
p("Отримати навички побудови застосунку канонічної структури. Код розкладено між бібліотеками, "
  "залежності керуються pub, дані читаються з файлів і JSON, зовнішній сервіс питається по HTTP, "
  "логіка покрита тестами, а доступ до тих самих товарів дає власний сервіс на пакеті shelf.")

b.add_heading("1.2 Завдання за варіантом", level=2)
p("Номер у наскрізному списку студентів курсу, відсортованому за прізвищем, 50. "
  "Варіантів 15, тож береться залишок. 50 дає варіант 5, складські залишки крамниці.")
p("Сутність одна, товар. Поля такі. Артикул, назва, категорія, кількість, ціна, дата останнього постачання. "
  "Кількість ціла, бо це штуки. Ціна дійсна. Дата це DateTime, щоб не сортувати постачання як текст.")
p("Робота має дві частини. Консоль читає і пише JSON, розбирає аргументи і ходить у відкритий каталог. "
  "Сервіс на shelf віддає ті самі товари трьома маршрутами.")

b.add_heading("1.3 Рішення", level=2)
p("Пакет називається shop_stock. У bin лежать лише дві точки входу. "
  "shop_stock.dart ставить код завершення, shop_server.dart відкриває порт 8080. "
  "Логіка в lib/src. Назовні її випускає фасад lib/shop_stock.dart. "
  "З lib/src чужий код не імпортує, і тести теж ходять через фасад.")
p("StockItem незмінний, поля final. StockStore тримає список у stock.json. "
  "Шлях зібраний через path, не склеюванням слешів. "
  "Поставки з текстового файлу читаються через openRead, рядок за рядком, файл цілком у пам'ять не береться.")
code("lib/src/stock_store.dart", 16, 40)
p("Порожній і відсутній файл дають порожній список. Битий JSON і JSON не тієї форми "
  "стають FormatException, консоль перетворює його на код завершення 1. "
  "Немає файлу для import-lines дає FileSystemException, теж код 1, без аварійного виходу.")
p("Команди чотири. list, add, import-lines, import-api. "
  "Опції щонайменше три. --file, --category, --min-qty. Довідка на --help. "
  "Помилки йдуть у stderr. Немає з'єднання і тайм-аут дають код 2, чужий HTTP-статус дає код 3, "
  "биті дані дають код 1.")
p("Зовнішній каталог це DummyJSON, адреса dummyjson.com/products, ключ не потрібен. "
  "Клієнт http.Client створюється на команду import-api і закривається в finally. "
  "Очікування відповіді обмежене 8 секундами, інакше піднімається TimeoutException. "
  "Успішний await ще не означає вдалий запит, код статусу перевіряється окремо. "
  "Тіло одразу стає списком StockItem через fromJson з явними as. "
  "Якщо форма тіла інша, TypeError перетворюється на FormatException.")
code("lib/src/shop_cli.dart", 150, 163)
p("Сервіс дає GET /items з фільтром category і minQty, GET /items/<sku> з 404, "
  "POST /items з 400 на бите тіло і 409 на повторний артикул. "
  "Відповідь має content-type application/json і charset utf-8. "
  "Проміжний обробник пише в журнал метод, шлях і код.")
code("lib/src/shop_server.dart", 26, 40)
p("minQty, який не є цілим числом, сервіс відхиляє кодом 400 ще до читання сховища. "
  "Той самий фільтр у консолі дає код 64, бо це помилка аргументів, а не тіла запиту.")
b.add_table([
    ["Пакет", "Навіщо", "Що розглядав замість нього"],
    ["path", "переносний шлях до JSON", "склеювання рядків зі слешем"],
    ["args", "команди і опції", "ручний розбір argv"],
    ["http", "запит до DummyJSON", "dart:io HttpClient"],
    ["shelf", "власний HTTP-сервіс", "сирий HttpServer"],
    ["shelf_router", "маршрут із <sku>", "ручні регулярні вирази"],
    ["test", "модульні тести, лише dev", "перевірка вручну"],
    ["lints", "правила аналізатора, лише dev", "analyzer без набору правил"],
], "Таблиця 1.1 - Залежності", widths_cm=[3.2, 6.2, 6.6])
p("test і lints лежать у dev_dependencies. Покупцю програми вони не потрібні. "
  "dart pub outdated на Dart 3.14.4 застарілих пакетів не показав, версії лишив як є.")
p("Прямих пакетів сім. Транзитивних сорок п'ять. Разом у pubspec.lock п'ятдесят два записи. "
  "Нижче скорочене дерево dart pub deps --style=compact.")
b.add_code((ROOT / "report" / "pub_deps.txt").read_text(encoding="utf-8").rstrip())

b.add_heading("1.4 Результати", level=2)
p("dart analyze зауважень не дав. dart test прогнав 25 тестів, усі пройшли. "
  "Мережа в тестах підмінена. Клієнт віддає готову відповідь, код 503 або виняток ClientException.")
p("Тести закривають серіалізацію товару, запис і читання JSON, фільтр консолі, "
  "відмови каталогу, закриття клієнта, тайм-аут і маршрути сервісу. "
  "Тимчасовий каталог створюється в setUp і прибирається в tearDown.")
fig("checks.png", "Рисунок 1.1 - Аналізатор і тести")
p("Консоль прочитала data/deliveries.txt, чотири рядки. "
  "Фільтр категорії напої і кількості від 10 лишив молоко і чай.")
fig("cli.png", "Рисунок 1.2 - Імпорт поставок і фільтр залишків")
p("Сервер на 127.0.0.1:8080 віддав той самий фільтр кодом 200, відсутній артикул кодом 404, "
  "бите тіло POST кодом 400. Журнал це записав.")
fig("http.png", "Рисунок 1.3 - Відповіді HTTP-сервісу")
p("dart run bin/shop_stock.dart --help зайняв 0,59 с. "
  "Файл після dart compile exe, build/shop_stock --help, зайняв 0,34 с. "
  "Нативний файл стартує швидше, бо не піднімає JIT.")
p("Повний код лежить у репозиторії https://github.com/LeoTkach/Dart_laby, каталог lab4.")

b.add_heading("Висновки", level=2)
p("Застосунок варіанта 5 зібраний як пакет. Дані товару лежать у JSON, поставки читаються потоком рядків, "
  "каталог DummyJSON перетворюється на ті самі об'єкти, а shelf віддає їх по HTTP. "
  "Аналізатор чистий, тести закривають серіалізацію, сховище, аргументи і маршрути.")

b.add_heading("ПЕРЕЛІК ВИКОРИСТАНИХ ДЖЕРЕЛ")
p("1. Effective Dart. URL: https://dart.dev/effective-dart (дата звернення: 17.12.2026).")
p("2. shelf. URL: https://pub.dev/packages/shelf (дата звернення: 17.12.2026).")
p("3. shelf_router. URL: https://pub.dev/packages/shelf_router (дата звернення: 17.12.2026).")
p("4. http. URL: https://pub.dev/packages/http (дата звернення: 17.12.2026).")
p("5. DummyJSON. Products. URL: https://dummyjson.com/docs/products (дата звернення: 17.12.2026).")
p("6. Баличев М. Д. Методичні вказівки до лабораторних та практичних робіт з дисципліни "
  "«Програмування мовою Dart». Харків : ХНУРЕ, 2026.")

b.save(OUT)
print("Saved:", OUT)
print("Saved:", convert_docx_to_pdf(OUT))
