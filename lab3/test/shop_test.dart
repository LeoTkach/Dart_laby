import 'package:shop_stock/shop_stock.dart';
import 'package:test/test.dart';

void main() {
  late AsyncRepository<StockItem> repo;
  late StockItem tea;
  late StockItem milk;

  setUp(() {
    repo = AsyncRepository<StockItem>(delay: Duration.zero);
    tea = StockItem.fromCsv('TEA-1|Чай чорний|напої|24|45.50|2026-11-02');
    milk = StockItem.fromCsv('MILK-2|Молоко 2.5%|напої|8|32.00|2026-12-18');
  });

  group('AsyncRepository', () {
    test('save і load повертають той самий товар', () async {
      await repo.save(tea);
      final loaded = await repo.load('TEA-1');
      expect(loaded, tea);
    });

    test('load невідомого артикула дає null', () async {
      expect(await repo.load('NONE-0'), isNull);
    });

    test('delete прибирає запис', () async {
      await repo.save(tea);
      expect(await repo.delete('TEA-1'), isTrue);
      expect(await repo.load('TEA-1'), isNull);
    });

    test('повторний save замінює кількість', () async {
      await repo.save(tea);
      final updated = StockItem.fromCsv(
        'TEA-1|Чай чорний|напої|10|45.50|2026-12-20',
      );
      await repo.save(updated);
      final loaded = await repo.load('TEA-1');
      expect(loaded?.quantity, 10);
    });
  });

  group('потік складу', () {
    test('watchAll зберігає порядок збереження', () async {
      await repo.save(tea);
      await repo.save(milk);
      await expectLater(
        repo.watchAll(gap: Duration.zero),
        emitsInOrder([tea, milk, emitsDone]),
      );
    });

    test('генератор віддає помилку', () async {
      Stream<StockItem> broken() async* {
        yield tea;
        throw StateError('збій датчика');
      }

      await expectLater(
        broken(),
        emitsInOrder([tea, emitsError(isStateError)]),
      );
    });

    test('конвеєр лишає короткі залишки', () async {
      final events = StockEvents();
      final pipeline = events.stream
          .where((event) => event.quantity < 10)
          .map((event) => event.sku)
          .take(2);
      final expectation = expectLater(
        pipeline,
        emitsInOrder(['MILK-2', 'JUC-4']),
      );
      events.changed(tea);
      events.changed(milk);
      events.changed(
        StockItem.fromCsv('JUC-4|Сік яблучний|напої|3|41.90|2026-12-01'),
      );
      events.changed(
        StockItem.fromCsv('BUN-2|Булочка з маком|випічка|4|16.50|2026-12-22'),
      );
      await events.close();
      await expectation;
    });
  });
}
