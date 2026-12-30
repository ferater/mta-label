import 'package:mta_label_domain/mta_label_domain.dart';
import 'package:test/test.dart';

void main() {
  final now = DateTime.utc(2026, 12, 28, 12, 0);

  BaseTemplate makeBase() => BaseTemplate(
    id: 'base-1',
    name: 'Koli 100x50',
    defaultPrinterId: 'printer-alx924',
    media: const MediaSpec(widthUm: 100000, heightUm: 50000, gapUm: 3000),
    elements: const {
      'el-title': TextElement(
        id: 'el-title',
        name: 'Ürün Adı',
        xUm: 5000,
        yUm: 4000,
        widthUm: 90000,
        heightUm: 10000,
        text: '{{product_name}}',
        fontSizePt: 14,
      ),
      'el-barcode': BarcodeElement(
        id: 'el-barcode',
        name: 'GS1 Barkod',
        xUm: 5000,
        yUm: 18000,
        widthUm: 80000,
        heightUm: 22000,
        symbology: BarcodeSymbology.gs1128,
        data: '(01){{gtin}}(21){{counter:serial}}',
      ),
    },
    elementOrder: const ['el-title', 'el-barcode'],
    createdAt: now,
    updatedAt: now,
  );

  group('DotConverter', () {
    test('converts micrometers accurately for 203 and 300 DPI', () {
      // 104 mm on 203 DPI (GA-2408T) and 300 DPI (ALX 924)
      expect(DotConverter.umToDots(104000, 203), equals(831));
      expect(DotConverter.umToDots(104000, 300), equals(1228));
      expect(DotConverter.umToMm(104500), equals(104.5));
      expect(DotConverter.mmToUm(104.5), equals(104500));
    });
  });

  group('TemplateInheritanceResolver', () {
    const resolver = TemplateInheritanceResolver();

    test('moving an element on Base propagates to non-overriding variants', () {
      final base = makeBase();
      final variantA = ProductVariant(
        id: 'var-a',
        baseTemplateId: base.id,
        sku: 'SKU-A',
        name: 'Ürün A',
        fieldValues: const {'product_name': 'Çiğ Köfte 500g'},
        overrides: const {
          'el-title': {ElementPropertyKeys.fontSizePt: 12.0},
        },
        createdAt: now,
        updatedAt: now,
      );

      // Move el-title on Base from x=5000 -> x=12000
      final movedBase = base.copyWith(
        elements: {
          ...base.elements,
          'el-title': base.elements['el-title']!.applyPropertyOverrides(const {
            ElementPropertyKeys.xUm: 12000,
          }),
        },
      );

      final effective = resolver.resolve(movedBase, variantA);
      final title = effective.elements.first as TextElement;

      expect(title.xUm, equals(12000)); // inherited from updated Base!
      expect(title.fontSizePt, equals(12.0)); // kept variant override!
      expect(
        effective.isPropertyOverridden('el-title', ElementPropertyKeys.fontSizePt),
        isTrue,
      );
      expect(
        effective.isPropertyOverridden('el-title', ElementPropertyKeys.xUm),
        isFalse,
      );
    });

    test('setting override equal to Base value automatically prunes override', () {
      final base = makeBase();
      final v0 = ProductVariant(
        id: 'var-a',
        baseTemplateId: base.id,
        sku: 'SKU-A',
        name: 'Ürün A',
        createdAt: now,
        updatedAt: now,
      );

      final v1 = resolver.setElementPropertyOverride(
        base: base,
        variant: v0,
        elementId: 'el-title',
        propertyKey: ElementPropertyKeys.xUm,
        newValue: 9000,
      );
      expect(v1.overrides['el-title']?[ElementPropertyKeys.xUm], equals(9000));

      final v2 = resolver.setElementPropertyOverride(
        base: base,
        variant: v1,
        elementId: 'el-title',
        propertyKey: ElementPropertyKeys.xUm,
        newValue: 5000,
      );
      expect(v2.overrides, isEmpty);
    });

    test('promoteSelectedToBase updates Base and cleans only selected override', () {
      final base = makeBase();
      final variant = ProductVariant(
        id: 'var-a',
        baseTemplateId: base.id,
        sku: 'SKU-A',
        name: 'Ürün A',
        overrides: const {
          'el-title': {
            ElementPropertyKeys.xUm: 15000,
            ElementPropertyKeys.fontSizePt: 11.0,
          },
          'el-barcode': {ElementPropertyKeys.yUm: 25000},
        },
        createdAt: now,
        updatedAt: now,
      );

      final result = resolver.promoteSelectedToBase(
        base: base,
        variant: variant,
        elementId: 'el-title',
        propertyKey: ElementPropertyKeys.xUm,
      );

      expect(result.promotedPropertyCount, equals(1));
      expect(result.updatedBase.elements['el-title']!.xUm, equals(15000));
      expect(
        (result.updatedBase.elements['el-title']! as TextElement).fontSizePt,
        equals(14.0),
      );
      expect(
        result.updatedVariant.overrides['el-title'],
        equals({ElementPropertyKeys.fontSizePt: 11.0}),
      );
      expect(
        result.updatedVariant.overrides['el-barcode'],
        equals({ElementPropertyKeys.yUm: 25000}),
      );
    });

    test('promoteAllToBase promotes all overrides and propagates to siblings', () {
      final base = makeBase();
      final variantA = ProductVariant(
        id: 'var-a',
        baseTemplateId: base.id,
        sku: 'SKU-A',
        name: 'Ürün A',
        overrides: const {
          'el-barcode': {ElementPropertyKeys.yUm: 24000},
        },
        createdAt: now,
        updatedAt: now,
      );
      final variantB = ProductVariant(
        id: 'var-b',
        baseTemplateId: base.id,
        sku: 'SKU-B',
        name: 'Ürün B',
        createdAt: now,
        updatedAt: now,
      );

      final result = resolver.promoteAllToBase(base: base, variant: variantA);
      expect(result.updatedVariant.hasLayoutOverrides, isFalse);
      expect(result.updatedBase.elements['el-barcode']!.yUm, equals(24000));

      final siblingResolved = resolver.resolve(result.updatedBase, variantB);
      final siblingBarcode = siblingResolved.elements[1] as BarcodeElement;
      expect(siblingBarcode.yUm, equals(24000));
    });

    test('resolves printer priority: runtime > variant > base', () {
      final base = makeBase();
      final variant = ProductVariant(
        id: 'var-a',
        baseTemplateId: base.id,
        sku: 'SKU-A',
        name: 'Ürün A',
        defaultPrinterIdOverride: 'printer-ga2408t',
        createdAt: now,
        updatedAt: now,
      );

      expect(
        resolver.resolveTargetPrinterId(base: base),
        equals('printer-alx924'),
      );
      expect(
        resolver.resolveTargetPrinterId(base: base, variant: variant),
        equals('printer-ga2408t'),
      );
      expect(
        resolver.resolveTargetPrinterId(
          base: base,
          variant: variant,
          runtimePrinterIdOverride: 'printer-override',
        ),
        equals('printer-override'),
      );
    });
  });

  group('Gs1AiValidator', () {
    test('validates fixed + variable AIs and inserts FNC1 only after variable AI', () {
      final parsed = Gs1AiValidator.parse(
        '(01)08690000000012(10)LOT42(17)261231(21)00001',
      );
      expect(parsed.isValid, isTrue);
      // (01) fixed 14 -> no FNC1; (10) variable -> FNC1; (17) fixed 6 -> no FNC1; (21) last -> no trailing FNC1
      expect(
        parsed.encodeWithFnc1(fnc1Token: '>8', leadingFnc1: true),
        equals('>8010869000000001210LOT42>8172612312100001'),
      );
      expect(
        parsed.encodeWithFnc1(fnc1Token: '<FNC1>', leadingFnc1: false),
        equals('010869000000001210LOT42<FNC1>172612312100001'),
      );
    });

    test('reports invalid fixed-length GTIN', () {
      final parsed = Gs1AiValidator.parse('(01)12345');
      expect(parsed.isValid, isFalse);
      expect(parsed.errors.first, contains('14 digits'));
    });
  });

  group('VariableEngine', () {
    const engine = VariableEngine();
    const resolver = TemplateInheritanceResolver();

    test('binds fields, counters, and dynamic dates into ResolvedLabel IR', () {
      final base = makeBase();
      final variant = ProductVariant(
        id: 'var-a',
        baseTemplateId: base.id,
        sku: 'SKU-A',
        name: 'Ürün A',
        fieldValues: const {
          'product_name': 'Şekerpare 250g ({{date+10d:dd.MM.yyyy}})',
          'gtin': '08690000000012',
        },
        createdAt: now,
        updatedAt: now,
      );

      final effective = resolver.resolve(base, variant);
      expect(engine.extractCounterKeys(effective.elements), equals({'serial'}));

      final resolved = engine.buildResolvedLabel(
        effective: effective,
        counterValues: const {'serial': '00042'},
        copies: 3,
        now: DateTime.utc(2026, 12, 20, 14, 30),
      );

      expect(resolved.copies, equals(3));
      expect(
        (resolved.elements[0] as ResolvedText).text,
        equals('Şekerpare 250g (30.12.2026)'),
      );
      expect(
        (resolved.elements[1] as ResolvedBarcode).data,
        equals('(01)08690000000012(21)00042'),
      );
    });

    test('resolves variable defaults with priority runtime > variant > base > inline', () {
      final base = makeBase().copyWith(
        defaultFieldValues: const {
          'product_name': 'Varsayılan Ürün',
          'lot': 'BASE-LOT',
        },
        elements: {
          ...makeBase().elements,
          'el-meta': const TextElement(
            id: 'el-meta',
            name: 'Lot',
            xUm: 5000,
            yUm: 12000,
            widthUm: 60000,
            heightUm: 6000,
            text: 'Lot: {{lot|INLINE-LOT}} / Batch: {{batch|B-01}}',
          ),
        },
        elementOrder: const ['el-title', 'el-meta', 'el-barcode'],
      );

      expect(
        engine.extractFieldKeys(base.elements.values),
        containsAll(['product_name', 'lot', 'batch', 'gtin']),
      );

      // Base-only preview uses base defaults + inline fallback
      final baseResolved = engine.buildResolvedLabel(
        effective: resolver.resolve(base),
        now: now,
      );
      expect(
        (baseResolved.elements[0] as ResolvedText).text,
        equals('Varsayılan Ürün'),
      );
      expect(
        (baseResolved.elements[1] as ResolvedText).text,
        equals('Lot: BASE-LOT / Batch: B-01'),
      );

      // Variant overrides base default; runtime overrides variant
      final variant = ProductVariant(
        id: 'var-d',
        baseTemplateId: base.id,
        sku: 'SKU-D',
        name: 'Ürün D',
        fieldValues: const {'lot': 'VAR-LOT'},
        createdAt: now,
        updatedAt: now,
      );
      final withRuntime = engine.buildResolvedLabel(
        effective: resolver.resolve(base, variant),
        runtimeData: const {'batch': 'RUN-99'},
        now: now,
      );
      expect(
        (withRuntime.elements[1] as ResolvedText).text,
        equals('Lot: VAR-LOT / Batch: RUN-99'),
      );
    });

    test('preserves free rotation on Text/Shape and snaps Barcode to 90 deg', () {
      const text = TextElement(
        id: 't1',
        name: 'Açılı Metin',
        xUm: 1000,
        yUm: 1000,
        widthUm: 30000,
        heightUm: 8000,
        text: 'Açılı',
        rotationDegrees: 45.5,
      );
      expect(text.isOrthogonalRotation, isFalse);
      expect(text.rotationDegrees, equals(45.5));
      final roundTripped =
          LabelElement.fromJson(text.toJson()) as TextElement;
      expect(roundTripped.rotationDegrees, equals(45.5));

      final rotatedNeg = text.applyPropertyOverrides(const {
        ElementPropertyKeys.rotation: -30.0,
      });
      expect(rotatedNeg.rotationDegrees, equals(330.0));

      final barcode = const BarcodeElement(
        id: 'b1',
        name: 'Barkod',
        xUm: 1000,
        yUm: 1000,
        widthUm: 40000,
        heightUm: 15000,
        symbology: BarcodeSymbology.code128,
        data: '12345',
      ).applyPropertyOverrides(const {
        ElementPropertyKeys.rotation: 47.0,
      });
      expect(barcode.rotationDegrees, equals(90.0));
      expect(barcode.rotation, equals(LabelRotation.deg90));
      expect(barcode.isOrthogonalRotation, isTrue);
    });

    test('omits non-printable elements from ResolvedLabel and extracts promptAtPrint keys', () {
      final base = makeBase().copyWith(
        elements: {
          'el-guide': const ShapeElement(
            id: 'el-guide',
            name: 'Kılavuz Çerçeve',
            xUm: 0,
            yUm: 0,
            widthUm: 100000,
            heightUm: 50000,
            shapeKind: ShapeKind.rectangle,
            printable: false,
          ),
          'el-title': const TextElement(
            id: 'el-title',
            name: 'Ürün Adı',
            xUm: 5000,
            yUm: 4000,
            widthUm: 90000,
            heightUm: 10000,
            text: '{{product_name}}',
            promptAtPrint: true,
          ),
          'el-serial': const TextElement(
            id: 'el-serial',
            name: 'Seri',
            xUm: 5000,
            yUm: 18000,
            widthUm: 50000,
            heightUm: 8000,
            text: 'NO: {{counter:serial}}',
            promptAtPrint: true,
          ),
          'el-hidden-cnt': const TextElement(
            id: 'el-hidden-cnt',
            name: 'Taslak Sayaç',
            xUm: 5000,
            yUm: 28000,
            widthUm: 50000,
            heightUm: 8000,
            text: '{{counter:draft_only}}',
            printable: false,
            promptAtPrint: true,
          ),
        },
        elementOrder: const ['el-guide', 'el-title', 'el-serial', 'el-hidden-cnt'],
        counterDefaults: const {
          'serial': CounterConfig(
            startValue: 100,
            step: 5,
            padWidth: 6,
            prefix: 'SN-',
          ),
        },
      );

      // JSON round-trip preserves printable, promptAtPrint, and counterDefaults
      final roundTripped = BaseTemplate.fromJson(base.toJson());
      expect(roundTripped.elements['el-guide']!.printable, isFalse);
      expect(roundTripped.elements['el-title']!.promptAtPrint, isTrue);
      expect(
        roundTripped.counterDefaults['serial']?.formatValue(100),
        equals('SN-000100'),
      );

      final effective = resolver.resolve(roundTripped);
      expect(engine.hasPromptablePlaceholders(roundTripped.elements['el-guide']!), isFalse);
      expect(engine.hasPromptablePlaceholders(roundTripped.elements['el-title']!), isTrue);
      expect(engine.extractPromptFieldKeys(effective.elements), equals({'product_name'}));
      expect(engine.extractPromptCounterKeys(effective.elements), equals({'serial'}));
      expect(
        engine.extractCounterKeys(effective.elements, printableOnly: true),
        equals({'serial'}),
      );

      final resolved = engine.buildResolvedLabel(
        effective: effective,
        runtimeData: const {'product_name': 'Lokum'},
        counterValues: const {'serial': 'SN-000100'},
      );
      // Guide shape and non-printable draft counter are omitted from print IR
      expect(resolved.elements.length, equals(2));
      expect(resolved.elements.map((e) => e.id), equals(['el-title', 'el-serial']));
    });

    test('compute2dModuleSizeDots scales DataMatrix and QR accurately with bounding box', () {
      // Short payload "DM-001" -> 14x14 ECC 200 matrix
      expect(estimateDataMatrixModules('DM-001'), equals(14));
      // 20x20 mm at 203 DPI (~160 dots) / 14 modules = 11 dots/module!
      final largeDm = compute2dModuleSizeDots(
        symbology: BarcodeSymbology.dataMatrix,
        data: 'DM-001',
        widthUm: 20000,
        heightUm: 20000,
        dpi: 203,
      );
      final smallDm = compute2dModuleSizeDots(
        symbology: BarcodeSymbology.dataMatrix,
        data: 'DM-001',
        widthUm: 8000,
        heightUm: 8000,
        dpi: 203,
      );
      expect(largeDm, equals(11));
      expect(smallDm, equals(4));
      expect(largeDm, greaterThan(smallDm));

      // QR Code V1 (21x21) for short string at 20x20 mm 203 DPI -> ~7 dots/module
      final qrMod = compute2dModuleSizeDots(
        symbology: BarcodeSymbology.qrCode,
        data: 'SKU:URN-001',
        widthUm: 20000,
        heightUm: 20000,
        dpi: 203,
        maxDots: 10,
      );
      expect(qrMod, equals(7));
    });

    test('CounterConfig.parseFormattedValue and parseCounterStartValuesFromRange', () {
      const cfg = CounterConfig(
        startValue: 100,
        step: 2,
        padWidth: 4,
        prefix: 'SN-',
        suffix: 'A',
      );
      expect(cfg.formatValue(100), equals('SN-0100A'));
      expect(cfg.parseFormattedValue('SN-0100A'), equals(100));
      expect(cfg.parseFormattedValue('WRONG'), isNull);

      expect(
        parseCounterStartValuesFromRange(
          'serial:SN-0100A..SN-0104A, sira:0009',
          configs: const {'serial': cfg},
        ),
        equals(const {'serial': 100, 'sira': 9}),
      );
      expect(parseCounterStartValuesFromRange(null), isEmpty);
      expect(parseCounterStartValuesFromRange(''), isEmpty);
    });

    test('BaseTemplate.historyVisibleFields and buildPrintDataSnapshot capture computed & date fields', () {
      final base = makeBase().copyWith(
        defaultFieldValues: const {'urun_kodu': 'RM035'},
        computedFields: {
          'lot_no': ComputedFieldDefinition(
            key: 'lot_no',
            parts: const [
              ComputedFieldPart(
                source: ComputedPartSource.date,
                value: 'yyMM',
              ),
              ComputedFieldPart(
                source: ComputedPartSource.variable,
                value: 'urun_kodu',
                transform: ComputedPartTransform.right,
                paramInt: 3,
              ),
              ComputedFieldPart(
                source: ComputedPartSource.counter,
                value: 'serial',
              ),
            ],
          ),
        },
        historyVisibleFields: const ['lot_no', 'product_name'],
      );

      final roundTripped = BaseTemplate.fromJson(base.toJson());
      expect(roundTripped.historyVisibleFields, equals(['lot_no', 'product_name']));

      final candidates = engine.extractHistoryCandidateFields(base);
      expect(candidates, containsAll(['lot_no', 'product_name', 'gtin', 'urun_kodu']));

      final variant = ProductVariant(
        id: 'var-snap',
        baseTemplateId: base.id,
        sku: 'SKU-1',
        name: 'Acidic 5L',
        fieldValues: const {
          'product_name': 'Acidic ({{date+30d:dd.MM.yyyy}})',
        },
        createdAt: now,
        updatedAt: now,
      );
      final effective = resolver.resolve(base, variant);
      final snap = engine.buildPrintDataSnapshot(
        effective: effective,
        counterValues: const {'serial': '03'},
        now: DateTime.utc(2026, 12, 1),
      );
      expect(snap['lot_no'], equals('261203503'));
      expect(snap['product_name'], equals('Acidic (31.12.2026)'));
      expect(snap['urun_kodu'], equals('RM035'));
    });
  });
}
