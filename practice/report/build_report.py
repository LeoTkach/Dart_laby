#!/usr/bin/env python3
"""Короткий звіт практичного заняття з Dart, варіант Б."""

from pathlib import Path

from docx import Document
from docx.enum.text import WD_ALIGN_PARAGRAPH, WD_LINE_SPACING
from docx.oxml.ns import qn
from docx.shared import Cm, Pt
from zvit import convert_docx_to_pdf

HERE = Path(__file__).resolve().parent
OUT = HERE / "Dart-ПЗ-Ткач Л.docx"

doc = Document()
section = doc.sections[0]
section.page_width = Cm(21.0)
section.page_height = Cm(29.7)
section.left_margin = Cm(2.0)
section.right_margin = Cm(1.0)
section.top_margin = Cm(2.0)
section.bottom_margin = Cm(2.0)


def set_run(run, *, size=14, bold=False, font="Times New Roman"):
    run.font.name = font
    run._element.rPr.rFonts.set(qn("w:eastAsia"), font)
    run.font.size = Pt(size)
    run.bold = bold


def add_p(text, *, bold=False, size=14, space_after=6, first_line=True):
    p = doc.add_paragraph()
    p.paragraph_format.line_spacing_rule = WD_LINE_SPACING.ONE_POINT_FIVE
    p.paragraph_format.space_after = Pt(space_after)
    p.paragraph_format.space_before = Pt(0)
    if first_line:
        p.paragraph_format.first_line_indent = Cm(1.27)
    run = p.add_run(text)
    set_run(run, size=size, bold=bold)
    return p


def add_h(text):
    p = doc.add_paragraph()
    p.paragraph_format.line_spacing_rule = WD_LINE_SPACING.ONE_POINT_FIVE
    p.paragraph_format.space_before = Pt(8)
    p.paragraph_format.space_after = Pt(4)
    run = p.add_run(text)
    set_run(run, size=14, bold=True)


def add_code(text):
    p = doc.add_paragraph()
    p.paragraph_format.line_spacing = 1.0
    p.paragraph_format.space_after = Pt(4)
    p.paragraph_format.space_before = Pt(2)
    run = p.add_run(text)
    set_run(run, size=10, font="Courier New")


def shade(cell, color="D9E2F3"):
    tc = cell._tc
    tcPr = tc.get_or_add_tcPr()
    shd = tcPr.makeelement(qn("w:shd"), {qn("w:fill"): color, qn("w:val"): "clear"})
    tcPr.append(shd)


def add_table(rows):
    table = doc.add_table(rows=len(rows), cols=len(rows[0]))
    table.style = "Table Grid"
    for i, row in enumerate(rows):
        for j, value in enumerate(row):
            cell = table.cell(i, j)
            cell.text = ""
            p = cell.paragraphs[0]
            p.paragraph_format.space_after = Pt(0)
            p.paragraph_format.line_spacing = 1.0
            run = p.add_run(value)
            set_run(run, size=10, bold=(i == 0))
            if i == 0:
                shade(cell)
    doc.add_paragraph()


add_p("Ткач Л. Я., ПЗПІ-23-5, збірна група 1, варіант Б, заняття 24.09.2026.", first_line=False, bold=True)
add_p(
    "Практичне заняття «Стиль коду та проєктування API». "
    "У розкладі ПЗПІ-23-5 практична з Dart стоїть 24.09.2026 о 14:55, це слот збірної групи 1.",
    first_line=False,
)

add_h("1 Порушення стилю")
add_p(
    "Фрагменти 1-8 розібрані нижче. Додаткові фрагменти 9 і 10 теж включені. "
    "У вихідній програмі варіанта Б аналізатор показав 30 зауважень."
)
add_table([
    ["№", "Правило і лінт", "Виправлення"],
    ["1", "UpperCamelCase для типів, lowerCamelCase для полів. Лінта на регістр константи немає, type_annotate_public_apis тут ні до чого", "maxRetries, HttpClientConfig, timeoutMs, baseUrl"],
    ["2", "PREFER isEmpty замість length == 0. Лінта немає. Зайвий print ловить avoid_print", "items.isEmpty, coupons.isNotEmpty"],
    ["3", "Не використовувати new. Лінт unnecessary_new. Колекції створювати літералами", "<String, int>{}, <Never>{}, <Never>[]"],
    ["4", "Не використовувати forEach з літералом функції. avoid_function_literals_in_foreach_calls", "цикл for або fold"],
    ["5", "Лямбда, що лише викликає функцію, зайва. unnecessary_lambdas", "map(formatName), where(isValidEmail), forEach(register)"],
    ["6", "Рядки збирати інтерполяцією. Лінта немає", "'Привіт, $name! Нових повідомлень: $count'"],
    ["7", "Не ставити ! без доведення. Лінта на сам ! немає", "if (nickname != null) print(nickname.toUpperCase())"],
    ["8", "Порожній catch ховає помилку. empty_catches", "не ловити Exception без обробки, дати parse кинути далі або повернути defaults явно"],
    ["9", "Позиційні bool. avoid_positional_boolean_parameters", "exportReport(path, overwrite: true, compress: false)"],
    ["10", "whereType замість ручного is і cast. Лінта немає", "items.whereType<Order>().toList()"],
])

add_h("2 Рефакторинг")
add_p(
    "Вихідна програма варіанта Б на Dart 3.14 не компілюється. "
    "Сирий List робить rental динамічним, і додавання cost дає тип num. "
    "Після типізації й конвеєрів вивід збігся з контрольним прикладом."
)
add_p("До, підрахунок виручки циклом.", first_line=False)
add_code(
    "int revenue(List rentals) {\n"
    "  var sum = 0;\n"
    "  for (var rental in rentals) {\n"
    "    sum += rental.cost;\n"
    "  }\n"
    "  return sum;\n"
    "}"
)
add_p("Після, той самий підсумок через fold.", first_line=False)
add_code(
    "int revenue(List<Rental> rentals) {\n"
    "  return rentals.fold(0, (sum, rental) => sum + rental.cost);\n"
    "}"
)
add_p("До, позиційні логічні параметри.", first_line=False)
add_code("String describe(Rental rental, bool withStation, bool upperCase)")
add_p("Після, виклик читається без оголошення.", first_line=False)
add_code("describe(rental, upperCase: false)")
add_p("До, лямбда лише викликає formatMinutes.", first_line=False)
add_code("durations.map((m) => formatMinutes(m))")
add_p("Після, tear-off.", first_line=False)
add_code("rentals.map((rental) => rental.minutes).map(formatMinutes)")
add_p(
    "Цикл друку підсумків за станціями лишено. "
    "Там немає накопичення, лише вивід уже зібраної карти, і for читається простіше за forEach. "
    "Інші цикли з сумою, лічильником і відбором замінені на fold, where і length."
)

add_h("3 Зауваження аналізатора")
add_table([
    ["Правило", "Рядок", "Як усунуто"],
    ["no_raw_types", "23, List rentals", "параметр став List<Rental>"],
    ["no_dynamic_casts", "26, rental.cost", "поле читається з запису Rental"],
    ["prefer_final_in_for_each", "25", "цикл замінено на fold"],
    ["prefer_final_locals", "32, var result", "список збирає where і map"],
    ["avoid_positional_boolean_parameters", "61", "withStation і upperCase стали іменованими"],
    ["unnecessary_lambdas", "85", "formatMinutes передано як tear-off"],
    ["avoid_function_literals_in_foreach_calls", "77", "друк іде циклом for"],
    ["strict_top_level_inference", "59", "formatMinutes має тип String"],
])
add_p("Після рефакторингу dart analyze не видає жодного зауваження.", first_line=False)

add_h("4 API класу BikeRental")
add_p(
    "Публічні поля bikeNumber, pickupStation, startedAt і tariff незмінні. "
    "Час завершення і станція повернення приватні, бо їх змінює лише finish. "
    "Порожній номер або чужий формат конструктор не приймає."
)
add_p(
    "BikeRental.start починає оренду зараз або в переданий момент. "
    "BikeRental.restore відновлює запис із журналу. "
    "isActive і returnStation це гетери. durationAt і costAt це методи, бо залежать від моменту часу. "
    "finish змінює стан і тому лишається методом."
)
add_code(
    "factory BikeRental.start({\n"
    "  required String bikeNumber,\n"
    "  required String pickupStation,\n"
    "  required Tariff tariff,\n"
    "  DateTime? startedAt,\n"
    "});\n"
    "bool get isActive;\n"
    "String? get returnStation;\n"
    "Duration durationAt(DateTime moment);\n"
    "int costAt(DateTime moment);\n"
    "void finish({required String returnStation, DateTime? endedAt});"
)
add_table([
    ["Ситуація", "Механізм", "Чому"],
    ["а, три тарифи", "sealed class Tariff і extends", "спільний виклик costFor, різні формули в підтипах"],
    ["б, корпоративна оренда", "extends BikeRental", "це та сама оренда зі знижкою і назвою компанії"],
    ["в, формат тривалості", "extension DurationLabel on Duration", "поведінка потрібна Duration у чеку, застосунку і звіті"],
    ["г, інтервал оренди і броні", "mixin Interval", "спільна поведінка без спільного предка предметної області"],
])
add_p(
    "Приватними лишились _endedAt, _returnStation, _bikeNumber і _startedUnits. "
    "У Dart підкреслення ховає ім'я від інших бібліотек, а не від іншого класу того самого файлу. "
    "Тому тариф і інтервал винесені в окремі бібліотеки lib."
)

add_h("5 Рецензування")
add_p(
    "Перший прохід показав, що гетер returnStation кидав StateError, доки оренда тривала. "
    "Гетер має бути безпечним, тому тепер він повертає String?. "
    "Другий висновок стосується duration. Гетер із DateTime.now не був би ідемпотентним, тому тривалість і вартість лишились методами з явним моментом. "
    "Третій висновок. Виклик describe(rental, true, false) був незрозумілий, іменовані параметри це прибрали."
)
add_p(
    "Самоперевірка за чек-листом. Виклики зрозумілі. Об'єкт у некоректному стані створити не можна. "
    "Внутрішній список назовні не віддається, бо клас його не зберігає. "
    "Документація публічного API проходить public_member_api_docs."
)

add_h("Вивід dart analyze")
add_code((HERE / "analyze.txt").read_text(encoding="utf-8").strip())

doc.save(OUT)
print("Saved", OUT)
print("Saved", convert_docx_to_pdf(OUT))
