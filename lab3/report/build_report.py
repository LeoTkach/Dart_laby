#!/usr/bin/env python3
"""Звіт ЛР3 «Програмування мовою Dart»."""

from pathlib import Path

from zvit import ReviewerInfo, StudentInfo, TitlePageConfig, ZvitBuilder, add_title_page, convert_docx_to_pdf

HERE = Path(__file__).resolve().parent
ROOT = HERE.parent
FIG = HERE / "figures"
OUT = HERE / "Dart-shop_stock-Ткач Л-лб3.docx"
RUN = (HERE / "run.txt").read_text(encoding="utf-8")

b = ZvitBuilder()


def p(text, **kw):
    b.add_paragraph(text, **kw)


def fig(name, caption):
    b.add_figure(FIG / name, caption)


def code(path, start, end):
    lines = (ROOT / path).read_text(encoding="utf-8").splitlines()
    b.add_code("\n".join(lines[start - 1:end]))


def metric(prefix):
    for line in RUN.splitlines():
        if line.startswith(prefix):
            return line
    return prefix


add_title_page(b, TitlePageConfig(
    report_kind="з лабораторної роботи №3",
    discipline="з дисципліни «Програмування мовою Dart»",
    student=StudentInfo("ПЗПІ-23-5", "Ткач Л. Я."),
    reviewer=ReviewerInfo("Баличев М. Д."),
))
b.start_body()

b.add_heading("1 АСИНХРОННА ТА ПАРАЛЕЛЬНА ОБРОБКА ДАНИХ")
b.add_heading("1.1 Мета роботи", level=2)
p("Отримати навички реалізації асинхронної та паралельної обробки даних засобами мови Dart. "
  "Future і async/await, потоки Stream, ізоляти, а також модульні тести для асинхронного коду.")

b.add_heading("1.2 Завдання за варіантом", level=2)
p("Варіант 5, складські залишки крамниці. Модель узята з лабораторної роботи 2. "
  "На цьому етапі диск і мережа ще не підключені, затримку імітує Future.delayed.")
p("З цієї роботи тести обов'язкові. У проєкті 7 модульних тестів на сховище і на потік.")

b.add_heading("1.3 Асинхронне сховище", level=2)
p("У analysis_options.yaml увімкнені unawaited_futures і discarded_futures. "
  "Навмисний виклик save() без await в асинхронній функції аналізатор підсвітив так. "
  "Missing an await for the Future computed by this expression.")
p("AsyncRepository має load, save і delete. Кожна операція повертає Future і чекає свою затримку.")
code("lib/async_repository.dart", 13, 29)
p("Якщо save викликати без await, одразу після виклику length ще 0. "
  "Запис з'являється лише після паузи. Це і є наслідок забутого await.")

b.add_heading("1.4 Очікування і помилки групи", level=2)
p("Три паузи по 500 мс виміряні Stopwatch. " + metric("Послідовно") + ". " + metric("Future.wait") + ". "
  "Асинхронність не зробила саму паузу коротшою. Вона прибрала простій, коли три очікування можуть іти разом.")
p("Далі одна з трьох паралельних операцій кинула StateError. "
  "Future.wait віддав лише цю помилку. Які сусідні операції встигли, з тексту винятку не видно.")
p("Розширення .wait кинуло ParallelWaitError. У полі values видно TEA-1, null і MILK-2. "
  "У полі errors видно null, текст про полицю DET-2 і знову null. "
  "Другий спосіб зберігає картину по місцях.")
p("try/catch навколо виклику без await помилку не спіймав. "
  "catch закінчився раніше, ніж Future завершився. Помилка випливла пізніше, уже поза цим try.")

b.add_heading("1.5 Потоки", level=2)
p("watchAll це генератор async*. Споживання йде через await for. "
  "Друк на початку тіла генератора з'явився лише після підписки. До неї генератор мовчав.")
code("lib/async_repository.dart", 31, 39)
p("StreamController отримав три події ще до listen. Усі три дійшли до слухача. "
  "Одноразовий контролер буферизує події, доки підписки немає.")
p("Підписка збережена в змінну і скасована явно. Після cancel друга подія вже не потрапила в список.")
p("Помилка в середині потоку зупинила await for після двох значень. "
  "listen з cancelOnError false отримав ще й третє значення після помилки.")
p("Друга підписка на одноразовий потік дала текст Bad state: Stream has already been listened to. "
  "Широкомовний потік прийняв двох слухачів, обидва отримали подію.")
p("Конвеєр where, map, take лишив артикули JUC-4 і BUN-2, тобто перші два короткі залишки.")

b.add_heading("1.6 Ізолят", level=2)
p("scoreStock згортає 180000000 згенерованих рядків залишку. Це синхронний цикл, його винесено в Isolate.run.")
p(metric("Синхронно") + ". " + metric("Isolate.run") + ". "
  "Числа близькі, бо робота та сама. Ізолят не робить цикл коротшим сам по собі. "
  "Він забирає цикл з головного ізолята.")
p("Глобальна змінна processed після Isolate.run лишилась 0. "
  "Ізолят має власну пам'ять. Замикання отримало копію змінної, зміна копії не повернулась у main.")
code("lib/heavy.dart", 7, 15)

b.add_heading("1.7 Тести", level=2)
p("Тести зібрані в group. setUp створює сховище з нульовою затримкою і два товари. "
  "expectLater перевіряє порядок watchAll і помилку генератора. "
  "Окремий тест ганяє конвеєр подій.")
code("test/shop_test.dart", 43, 51)

b.add_heading("1.8 Результати", level=2)
p("dart analyze зауважень не дав. dart test прогнав 7 тестів, усі пройшли.")
fig("analyze.png", "Рисунок 1.1 - Вивід dart analyze")
fig("test.png", "Рисунок 1.2 - Вивід dart test")
fig("run.png", "Рисунок 1.3 - Асинхронні досліди, потоки та ізолят")
p("Повний код лежить у репозиторії https://github.com/LeoTkach/Dart_laby, каталог lab3.")

b.add_heading("Висновки", level=2)
p("До моделі складу додано асинхронне сховище, потік подій та ізолят. "
  "Виміри показали різницю між послідовним очікуванням і Future.wait. "
  "ParallelWaitError зберігає більше відомостей про групову помилку, ніж Future.wait. "
  "Тести закривають збереження, видалення, порядок потоку і помилку генератора.")

b.add_heading("ПЕРЕЛІК ВИКОРИСТАНИХ ДЖЕРЕЛ")
p("1. Concurrency in Dart. URL: https://dart.dev/language/concurrency (дата звернення: 24.12.2026).")
p("2. Asynchronous programming: futures, async, await. URL: https://dart.dev/libraries/async/async-await (дата звернення: 24.12.2026).")
p("3. Futures and error handling. URL: https://dart.dev/libraries/async/futures-error-handling (дата звернення: 24.12.2026).")
p("4. Asynchronous programming: streams. URL: https://dart.dev/libraries/async/using-streams (дата звернення: 24.12.2026).")
p("5. Creating streams in Dart. URL: https://dart.dev/libraries/async/creating-streams (дата звернення: 24.12.2026).")
p("6. Isolates. URL: https://dart.dev/language/isolates (дата звернення: 24.12.2026).")
p("7. Testing Dart code. URL: https://dart.dev/tools/testing (дата звернення: 24.12.2026).")
p("8. Баличев М. Д. Методичні вказівки до лабораторних та практичних робіт з дисципліни "
  "«Програмування мовою Dart». Харків : ХНУРЕ, 2026.")

b.save(OUT)
print("Saved:", OUT)
print("Saved:", convert_docx_to_pdf(OUT))
