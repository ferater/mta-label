import 'package:mta_label_domain/mta_label_domain.dart';
import 'package:mta_server_db/mta_server_db.dart';
import 'package:test/test.dart';

void main() {
  late MtaServerDatabase db;

  setUp(() {
    db = MtaServerDatabase.inMemory();
  });

  tearDown(() async {
    await db.close();
  });

  test('persists printers, base templates, variants, and print history', () async {
    final printers = DriftPrinterRepository(db);
    final bases = DriftBaseTemplateRepository(db);
    final variants = DriftProductVariantRepository(db);
    final jobs = DriftPrintJobRepository(db);
    final now = DateTime.utc(2026, 12, 28, 12, 0);

    final alx = PrinterProfile.alx924Preset(
      id: 'alx-1',
      name: 'Hat 1 ALX 924',
      host: '192.168.1.40',
      updatedAt: now,
    );
    await printers.upsert(alx);
    expect((await printers.findById('alx-1'))?.dpi, equals(300));

    final base = BaseTemplate(
      id: 'base-1',
      name: 'Koli Etiketi',
      defaultPrinterId: alx.id,
      media: const MediaSpec(widthUm: 100000, heightUm: 50000),
      elements: const {
        'el-1': TextElement(
          id: 'el-1',
          name: 'Başlık',
          xUm: 5000,
          yUm: 5000,
          widthUm: 80000,
          heightUm: 10000,
          text: '{{urun}}',
        ),
      },
      elementOrder: const ['el-1'],
      defaultFieldValues: const {'urun': 'Örnek Ürün'},
      createdAt: now,
      updatedAt: now,
    );
    await bases.upsert(base);
    final loadedBase = await bases.findById('base-1');
    expect(loadedBase?.defaultFieldValues, equals({'urun': 'Örnek Ürün'}));

    final variant = ProductVariant(
      id: 'var-1',
      baseTemplateId: base.id,
      sku: 'URN-01',
      name: 'Ürün 1',
      fieldValues: const {'urun': 'Çiğ Köfte'},
      overrides: const {
        'el-1': {ElementPropertyKeys.xUm: 9000},
      },
      createdAt: now,
      updatedAt: now,
    );
    await variants.upsert(variant);

    final loadedVar = await variants.findById('var-1');
    expect(loadedVar?.overrides['el-1']?['xUm'], equals(9000));

    await jobs.insert(
      PrintJobRecord(
        id: 'job-1',
        baseTemplateId: base.id,
        variantId: variant.id,
        printerId: alx.id,
        printerNameSnapshot: alx.name,
        protocolUsed: KnownProtocols.easyplug,
        copies: 3,
        status: PrintJobStatus.completed,
        resolvedDataSnapshot: const {'urun': 'Çiğ Köfte'},
        counterRangeUsed: 'serial:00001..00003',
        createdAt: now,
        completedAt: now,
      ),
    );

    final history = await jobs.listRecent(printerId: alx.id);
    expect(history.length, equals(1));
    expect(history.first.counterRangeUsed, equals('serial:00001..00003'));
  });

  test('allocates atomic non-overlapping serial counter ranges concurrently', () async {
    final counters = DriftSerialCounterRepository(db);

    final results = await Future.wait([
      counters.allocateNext(
        key: 'serial',
        scope: CounterScope.base,
        scopeRefId: 'base-1',
        count: 3,
      ),
      counters.allocateNext(
        key: 'serial',
        scope: CounterScope.base,
        scopeRefId: 'base-1',
        count: 3,
      ),
    ]);

    final allValues = [...results[0].values, ...results[1].values]..sort();
    expect(allValues, equals([1, 2, 3, 4, 5, 6]));
  });
}
