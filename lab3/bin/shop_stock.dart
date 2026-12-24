import 'dart:async';
import 'dart:io';
import 'dart:isolate';

import 'package:shop_stock/input.dart';
import 'package:shop_stock/shop_stock.dart';

/// Лічильник, який ізолят не повинен змінити в головному ізоляті.
var processed = 0;

/// Точка входу. Ганяє асинхронні досліди і друкує числа для звіту.
Future<void> main() async {
  final repo = AsyncRepository<StockItem>(
    delay: const Duration(milliseconds: 40),
  );
  for (final line in rawLines) {
    final item = parseCsv(line).item;
    if (item != null) {
      await repo.save(item);
    }
  }
  stdout.writeln('Збережено ${repo.length}');

  final tea = await repo.load('TEA-1');
  stdout.writeln(tea == null ? 'TEA-1 немає' : 'Завантажено ${tea.name}');

  await compareWaits();
  await compareWaitErrors();
  await showForgottenAwait();
  await showUncaughtWithoutAwait();
  await consumeGenerator(repo);
  await showLazyGenerator(repo);
  await bufferedEvents();
  await listenAndCancel();
  await compareStreamErrors();
  await compareBroadcast();
  await transformStream();
  await compareIsolate();
  await isolateGlobal();
}

/// Три операції по 500 мс, спочатку послідовно, потім разом.
Future<void> compareWaits() async {
  Future<void> tick() =>
      Future<void>.delayed(const Duration(milliseconds: 500));

  final sequential = Stopwatch()..start();
  await tick();
  await tick();
  await tick();
  sequential.stop();

  final parallel = Stopwatch()..start();
  await Future.wait([tick(), tick(), tick()]);
  parallel.stop();

  stdout.writeln('Послідовно ${sequential.elapsedMilliseconds} мс');
  stdout.writeln('Future.wait ${parallel.elapsedMilliseconds} мс');
}

/// Одна з трьох паралельних операцій падає.
Future<void> compareWaitErrors() async {
  Future<String> ok(String name) async {
    await Future<void>.delayed(const Duration(milliseconds: 30));
    return name;
  }

  Future<String> bad() async {
    await Future<void>.delayed(const Duration(milliseconds: 20));
    throw StateError('полиця DET-2 недоступна');
  }

  try {
    await Future.wait([ok('TEA-1'), bad(), ok('MILK-2')]);
  } catch (error) {
    stdout.writeln('Future.wait спіймав ${error.runtimeType}: $error');
  }

  try {
    await [ok('TEA-1'), bad(), ok('MILK-2')].wait;
  } on ParallelWaitError<List<String?>, List<AsyncError?>> catch (error) {
    stdout.writeln('ParallelWaitError values ${error.values}');
    stdout.writeln('ParallelWaitError errors ${error.errors}');
  }
}

/// Виклик без await. Далі в коді його вже немає, тут лише показ.
Future<void> showForgottenAwait() async {
  final repo = AsyncRepository<StockItem>(
    delay: const Duration(milliseconds: 40),
  );
  final item = StockItem.fromCsv('TEA-1|Чай чорний|напої|24|45.50|2026-11-02');
  unawaited(repo.save(item));
  stdout.writeln('Одразу після save без очікування length ${repo.length}');
  await Future<void>.delayed(const Duration(milliseconds: 60));
  stdout.writeln('Після паузи length ${repo.length}');
}

/// try/catch навколо виклику без await не ловить пізню помилку.
Future<void> showUncaughtWithoutAwait() async {
  Future<void> boom() async {
    await Future<void>.delayed(const Duration(milliseconds: 20));
    throw StateError('збій запису');
  }

  final surfaced = Completer<Object>();
  runZonedGuarded(
    () {
      try {
        unawaited(boom());
        stdout.writeln('try навколо виклику без await не зайшов у catch');
      } catch (error) {
        stdout.writeln('неочікувано спіймано $error');
      }
    },
    (error, _) {
      stdout.writeln('помилка випливла пізніше, уже поза try: $error');
      surfaced.complete(error);
    },
  );
  await surfaced.future;
}

/// Генератор async* і споживання через await for.
Future<void> consumeGenerator(AsyncRepository<StockItem> repo) async {
  stdout.writeln('await for');
  await for (final item in repo.watchAll(
    gap: const Duration(milliseconds: 5),
  )) {
    stdout.writeln('  ${item.sku}');
    if (item.sku == 'COF-3') {
      break;
    }
  }
}

/// Тіло генератора не стартує, доки немає підписки.
Future<void> showLazyGenerator(AsyncRepository<StockItem> repo) async {
  Stream<StockItem> lazy() async* {
    stdout.writeln('генератор стартував');
    yield* repo.watchAll(gap: Duration.zero);
  }

  final stream = lazy();
  stdout.writeln('генератор створено, підписки ще немає');
  await stream.first;
}

/// Три події до підписки не губляться в одноразовому контролері.
Future<void> bufferedEvents() async {
  final events = StockEvents();
  final tea = StockItem.fromCsv('TEA-1|Чай чорний|напої|24|45.50|2026-11-02');
  events.changed(tea, kind: 'надходження');
  events.changed(tea, kind: 'продаж');
  events.changed(tea, kind: 'інвентаризація');

  final seen = <String>[];
  final done = Completer<void>();
  final sub = events.stream.listen((event) {
    seen.add(event.kind);
    if (seen.length == 3) {
      done.complete();
    }
  });
  await done.future;
  await sub.cancel();
  await events.close();
  stdout.writeln('Події до підписки ${seen.join(', ')}');
}

/// listen зберігає підписку і скасовує її явно.
Future<void> listenAndCancel() async {
  final events = StockEvents();
  final tea = StockItem.fromCsv('TEA-1|Чай чорний|напої|24|45.50|2026-11-02');
  final seen = <String>[];
  final sub = events.stream.listen((event) => seen.add(event.sku));
  events.changed(tea);
  await Future<void>.delayed(Duration.zero);
  await sub.cancel();
  events.changed(tea);
  await Future<void>.delayed(Duration.zero);
  await events.close();
  stdout.writeln('Після cancel отримано ${seen.length}');
}

/// Помилка в середині потоку. await for і listen поводяться по-різному.
Future<void> compareStreamErrors() async {
  Stream<int> broken() {
    final controller = StreamController<int>();
    unawaited(() async {
      controller.add(1);
      controller.add(2);
      controller.addError(StateError('збій датчика'));
      controller.add(3);
      await controller.close();
    }());
    return controller.stream;
  }

  final fromAwaitFor = <int>[];
  try {
    await for (final value in broken()) {
      fromAwaitFor.add(value);
    }
  } catch (error) {
    stdout.writeln('await for зупинився на $error, встиг $fromAwaitFor');
  }

  final fromListen = <int>[];
  final done = Completer<void>();
  final sub = broken().listen(
    fromListen.add,
    onError: (Object error) {
      stdout.writeln('listen onError $error, далі слухає');
    },
    onDone: done.complete,
    cancelOnError: false,
  );
  await done.future;
  await sub.cancel();
  stdout.writeln('listen зібрав $fromListen');
}

/// Повторна підписка на одноразовий потік і дві підписки на broadcast.
Future<void> compareBroadcast() async {
  final single = StreamController<int>();
  final first = single.stream.listen((_) {});
  try {
    single.stream.listen((_) {});
  } catch (error) {
    stdout.writeln('Друга підписка: $error');
  }
  await first.cancel();
  await single.close();

  final events = BroadcastStockEvents();
  final left = <String>[];
  final right = <String>[];
  final subA = events.stream.listen((event) => left.add(event.sku));
  final subB = events.stream.listen((event) => right.add(event.sku));
  events.changed(
    StockItem.fromCsv('TEA-1|Чай чорний|напої|24|45.50|2026-11-02'),
  );
  await Future<void>.delayed(Duration.zero);
  await subA.cancel();
  await subB.cancel();
  await events.close();
  stdout.writeln('Broadcast отримали ${left.length} і ${right.length}');
}

/// Конвеєр where, map, take над подіями складу.
Future<void> transformStream() async {
  final events = StockEvents();
  final items = [
    StockItem.fromCsv('TEA-1|Чай чорний|напої|24|45.50|2026-11-02'),
    StockItem.fromCsv('JUC-4|Сік яблучний|напої|3|41.90|2026-12-01'),
    StockItem.fromCsv('BUN-2|Булочка з маком|випічка|4|16.50|2026-12-22'),
    StockItem.fromCsv('MILK-2|Молоко 2.5%|напої|8|32.00|2026-12-18'),
  ];
  final pipeline = events.stream
      .where((event) => event.quantity < 10)
      .map((event) => event.sku)
      .take(2);
  final seen = <String>[];
  final done = Completer<void>();
  final sub = pipeline.listen(seen.add, onDone: done.complete);
  for (final item in items) {
    events.changed(item);
  }
  await events.close();
  await done.future;
  await sub.cancel();
  stdout.writeln('Конвеєр ${seen.join(', ')}');
}

/// Важкий підрахунок у головному ізоляті і в Isolate.run.
Future<void> compareIsolate() async {
  final local = Stopwatch()..start();
  final localScore = scoreStock(heavySize);
  local.stop();

  final remote = Stopwatch()..start();
  final remoteScore = await Isolate.run(() => scoreStock(heavySize));
  remote.stop();

  stdout.writeln(
    'Синхронно ${local.elapsedMilliseconds} мс, score $localScore',
  );
  stdout.writeln(
    'Isolate.run ${remote.elapsedMilliseconds} мс, score $remoteScore',
  );
}

/// Ізолят має власну пам'ять, глобальна змінна головного ізолята не змінюється.
Future<void> isolateGlobal() async {
  processed = 0;
  await Isolate.run(() {
    processed += 1;
    return processed;
  });
  stdout.writeln('Після Isolate.run processed у main дорівнює $processed');
}
