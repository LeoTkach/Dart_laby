# shop_stock

Складські залишки крамниці. Варіант 5 зі списку предметних областей курсу «Програмування мовою Dart». Номер у наскрізному списку студентів курсу, відсортованому за прізвищем, 50. Залишок від ділення на 15 дає варіант 5.

Товар має артикул, назву, категорію, кількість, ціну і дату останнього постачання. Кількість ціла, бо це штуки на полиці. Ціна дійсна. Дата це `DateTime`, а не рядок, щоб не порівнювати постачання як текст.

## Як запущено

```bash
dart pub get
dart run bin/shop_stock.dart --file data import-lines --path data/deliveries.txt
dart run bin/shop_stock.dart --file data list
dart run bin/shop_stock.dart --file data list --category напої --min-qty 10
dart run bin/shop_stock.dart --file data import-api
dart run bin/shop_server.dart data
```

Сервер слухає `127.0.0.1:8080`.

```bash
curl 'http://127.0.0.1:8080/items?category=напої'
curl http://127.0.0.1:8080/items/TEA-1
curl -X POST http://127.0.0.1:8080/items \
  -H 'content-type: application/json' \
  -d '{"sku":"SUGAR-1","name":"Цукор","category":"крупи","quantity":8,"price":28.0,"suppliedOn":"2026-12-16T00:00:00.000Z"}'
```

Немає артикула відповідь 404. Бите тіло POST дає 400. Повторний артикул дає 409.

## З чого складається

`bin/` лише запускає процес. `shop_stock.dart` ставить код завершення, `shop_server.dart` відкриває порт. Уся логіка в `lib/src/`, назовні її випускає фасад `lib/shop_stock.dart`. Так тести імпортують код, а чужий пакет не лізе в `lib/src/`.

`StockItem` незмінний. Поля `final`, бо залишок міняється новим записом, а не правкою старого об'єкта. `StockStore` тримає список у `stock.json` поруч із каталогом, шлях зібраний через `path`, не склеюванням слешів.

## Залежності

`path` будує шлях до JSON. Альтернатива була конкатенація рядків. На Windows і в тестах з тимчасовим каталогом вона ламає роздільник.

`args` розбирає команди `list`, `add`, `import-lines`, `import-api` і опції `--file`, `--category`, `--min-qty`. Ручний розбір `argv` довший і гірше показує довідку.

`http` ходить у DummyJSON (`https://dummyjson.com/products`), ключ не потрібен. `dart:io` `HttpClient` вміє те саме, але відповідь доводиться збирати з потоку байтів самому. На команду `import-api` створюється `http.Client`, запит іде через нього, і клієнт закривається в `finally`.

`shelf` і `shelf_router` тримають власний HTTP-сервіс. Сирий `HttpServer` змусив би самому розкладати метод, шлях і код відповіді. `shelf_router` дає `<sku>` в шляху замість ручних регулярних виразів.

`test` лежить у `dev_dependencies`, бо покупцю програми тести не потрібні. `lints` теж лише для розробки. Альтернатива `lints` була б `analyzer` без готового набору правил.

`dart pub outdated` на Dart 3.14.4 не показав застарілих пакетів, тож версії лишив як є. Стрибок мажорної версії `shelf` або `http` чіпав би маршрути, його без повторного прогону тестів не беру.

Прямих пакетів сім. Транзитивних сорок п'ять. Разом у `pubspec.lock` п'ятдесят два записи. Дерево з `dart pub deps --style=compact` таке.

```
Dart SDK 3.14.4
shop_stock 0.1.0

dependencies:
- args 2.7.0
- http 1.7.0 [async http_parser meta web]
- path 1.9.1
- shelf 1.4.3 [async collection http_parser path stack_trace stream_channel]
- shelf_router 1.1.5 [http_methods meta shelf]

dev dependencies:
- lints 6.1.0
- test 1.34.0 [analyzer async boolean_selector collection coverage http_multi_server io matcher package_config path pool shelf shelf_packages_handler shelf_static shelf_web_socket source_span stack_trace stream_channel test_api test_core typed_data web_socket_channel webkit_inspection_protocol yaml]

transitive dependencies:
- _fe_analyzer_shared 112.0.0 [meta yaml]
- analyzer 14.8.0 [_fe_analyzer_shared collection convert crypto glob meta package_config path pub_semver source_span watcher yaml]
- async 2.13.1 [collection meta]
- boolean_selector 2.1.2 [source_span string_scanner]
- cli_config 0.2.0 [args yaml]
- cli_util 0.6.2 [ffi meta path]
- collection 1.19.1
- convert 3.1.2 [typed_data]
- coverage 1.16.2 [args cli_config cli_util glob logging meta package_config path source_maps stack_trace vm_service yaml]
- crypto 3.0.8
- ffi 2.2.0
- file 7.0.1 [meta path]
- frontend_server_client 4.2.0 [async package_config path]
- glob 2.2.0 [async collection file path string_scanner]
- http_methods 1.1.1
- http_multi_server 3.2.3 [async]
- http_parser 4.1.3 [collection source_span string_scanner typed_data]
- io 1.1.0 [meta path string_scanner]
- logging 1.3.0
- matcher 0.12.20 [async meta stack_trace term_glyph test_api]
- meta 1.19.0
- mime 2.1.0
- package_config 3.0.0 [meta]
- pool 1.5.3 [async stack_trace]
- pub_semver 2.2.1 [collection]
- shelf_packages_handler 3.0.3 [path shelf shelf_static]
- shelf_static 1.2.1 [convert http_parser mime path shelf]
- shelf_web_socket 3.0.0 [shelf stream_channel web_socket_channel]
- source_map_stack_trace 2.1.2 [path source_maps stack_trace]
- source_maps 0.10.14 [source_span]
- source_span 1.10.2 [collection path term_glyph]
- stack_trace 1.12.2 [path]
- stream_channel 2.1.4 [async]
- string_scanner 1.4.1 [source_span]
- term_glyph 1.2.2
- test_api 0.7.16 [async boolean_selector collection meta source_span stack_trace stream_channel string_scanner term_glyph]
- test_core 0.6.22 [analyzer args async boolean_selector collection coverage frontend_server_client glob io meta package_config path pool pub_semver source_map_stack_trace source_maps source_span stack_trace stream_channel test_api vm_service yaml]
- typed_data 1.4.0 [collection]
- vm_service 15.4.0
- watcher 1.2.1 [async path]
- web 1.1.2
- web_socket 1.0.1 [web]
- web_socket_channel 3.0.3 [async crypto stream_channel web web_socket]
- webkit_inspection_protocol 1.2.1 [logging]
- yaml 3.1.4 [collection source_span string_scanner]
```

`dart run bin/shop_stock.dart --help` зайняв 0,59 с. Зібраний `dart compile exe` файл `build/shop_stock --help` зайняв 0,34 с. Нативний файл стартує швидше, бо не піднімає JIT.

## Мережа і файли

Відмови обробляються окремо, процес через них не падає.

Немає з'єднання. `SocketException` або `ClientException`. Команда закінчується кодом 2.

Запит не вклався в 8 секунд. `TimeoutException`. Код завершення 2.

Сервер відповів не 2xx. `HttpStatusException`. Код завершення 3. Сам `await` при цьому не кидає виняток, код статусу перевіряється окремо.

Тіло не JSON або JSON не тієї форми. `TypeError` від `as` перетворюється на `FormatException`. Код завершення 1.

`stock.json` не список товарів теж дає `FormatException` і код 1.

Немає файлу для `import-lines`. `FileSystemException`. Код завершення 1, текст іде в stderr.

У тестах живого запиту немає. `_ScriptedClient` підсовує готову відповідь або виняток. Окремий тест перевіряє, що `import-api` викликає `close` навіть після тайм-ауту.

## late

У тестах `late Directory temp` отримує тимчасовий каталог у `setUp`. Поле не можна ініціалізувати на місці оголошення, бо каталог створюється асинхронно перед кожним тестом. Якщо `setUp` не відпрацює, `tearDown` впаде одразу, а не піде в чужий шлях.

Оператора `!` і типу `dynamic` у коді немає.

Репозиторій https://github.com/LeoTkach/Dart_laby, каталог lab4.
