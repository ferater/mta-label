import 'package:mta_label_domain/mta_label_domain.dart';
import 'package:test/test.dart';

void main() {
  const engine = VariableEngine();
  final fixedNow = DateTime(2026, 1, 31, 9, 30);

  group('Calendar Date / SKT offsets & dynamic shelf-life', () {
    test('supports d, w, M, y and compound offsets with end-of-month clamping', () {
      expect(
        engine.evaluate('{{date+90d:dd.MM.yyyy}}', now: fixedNow),
        equals('01.05.2026'),
      );
      expect(
        engine.evaluate('{{date+2w:dd.MM.yyyy}}', now: fixedNow),
        equals('14.02.2026'),
      );
      // Jan 31 + 1M in non-leap year clamps to Feb 28
      expect(
        engine.evaluate('{{date+1M:dd.MM.yyyy}}', now: fixedNow),
        equals('28.02.2026'),
      );
      // Jan 31 + 1M in leap year 2028 clamps to Feb 29
      expect(
        engine.evaluate('{{date+1M:dd.MM.yyyy}}', now: DateTime(2028, 1, 31)),
        equals('29.02.2028'),
      );
      // Compound offset +1y6M
      expect(
        engine.evaluate('{{date+1y6M:dd.MM.yyyy}}', now: DateTime(2026, 12, 30)),
        equals('30.06.2028'),
      );
      // Negative offset -7d
      expect(
        engine.evaluate('{{date-7d:dd.MM.yyyy}}', now: fixedNow),
        equals('24.01.2026'),
      );
    });

    test('supports dynamic field-driven shelf-life and extracts nested field key', () {
      const el = TextElement(
        id: 'skt_el',
        name: 'SKT',
        xUm: 0,
        yUm: 0,
        widthUm: 50000,
        heightUm: 8000,
        text: 'SKT: {{date+{{raf_omru|90}}d:dd.MM.yyyy}}',
      );
      expect(engine.extractFieldKeys([el]), equals({'raf_omru'}));

      // Uses inline default (90d) when raf_omru omitted
      expect(
        engine.evaluate(el.text, now: DateTime(2026, 12, 30)),
        equals('SKT: 30.03.2027'),
      );
      // Uses label-specific raf_omru (15d) when supplied
      expect(
        engine.evaluate(
          el.text,
          fields: const {'raf_omru': '15'},
          now: DateTime(2026, 12, 30),
        ),
        equals('SKT: 14.01.2027'),
      );
    });
  });

  group('Computed Fields (Visual Part-by-Part Builder)', () {
    final lotDef = ComputedFieldDefinition(
      key: 'lot_no',
      label: 'Lot Numarası',
      parts: const [
        ComputedFieldPart(
          source: ComputedPartSource.variable,
          value: 'uretim_yili',
          transform: ComputedPartTransform.right,
          paramInt: 2,
        ),
        ComputedFieldPart(
          source: ComputedPartSource.variable,
          value: 'uretim_ayi',
          transform: ComputedPartTransform.padLeft,
          paramInt: 2,
          paramText: '0',
        ),
        ComputedFieldPart(
          source: ComputedPartSource.variable,
          value: 'urun_kodu',
          transform: ComputedPartTransform.digitsOnly,
        ),
        ComputedFieldPart(
          source: ComputedPartSource.variable,
          value: 'sira_no',
          transform: ComputedPartTransform.padLeft,
          paramInt: 2,
          paramText: '0',
        ),
      ],
    );

    test('builds 261203503 from uretim_yili, uretim_ayi, urun_kodu, sira_no', () {
      final result = engine.evaluate(
        'LOT: {{lot_no}}',
        fields: const {
          'uretim_yili': '2026',
          'uretim_ayi': '12',
          'urun_kodu': 'RM035',
          'sira_no': '3',
        },
        computedFields: {'lot_no': lotDef},
      );
      expect(result, equals('LOT: 261203503'));
    });

    test('manual override takes precedence over computed field when non-empty', () {
      final result = engine.evaluate(
        'LOT: {{lot_no}}',
        fields: const {
          'uretim_yili': '2026',
          'uretim_ayi': '12',
          'urun_kodu': 'RM035',
          'sira_no': '03',
          'lot_no': 'MANUAL-99',
        },
        computedFields: {'lot_no': lotDef},
      );
      expect(result, equals('LOT: MANUAL-99'));
    });

    test('extractFieldKeys & extractCounterKeys expand computed field dependencies', () {
      final lotWithCounter = ComputedFieldDefinition(
        key: 'lot_auto',
        parts: const [
          ComputedFieldPart(source: ComputedPartSource.date, value: 'yyMM'),
          ComputedFieldPart(
            source: ComputedPartSource.variable,
            value: 'urun_kodu',
            transform: ComputedPartTransform.digitsOnly,
          ),
          ComputedFieldPart(
            source: ComputedPartSource.counter,
            value: 'sira',
            transform: ComputedPartTransform.padLeft,
            paramInt: 2,
          ),
        ],
      );
      const barcode = BarcodeElement(
        id: 'bc1',
        name: 'GS1',
        xUm: 0,
        yUm: 0,
        widthUm: 60000,
        heightUm: 20000,
        symbology: BarcodeSymbology.gs1128,
        data: '(10){{lot_auto}}',
        promptAtPrint: true,
      );

      final fields = engine.extractFieldKeys(
        [barcode],
        computedFields: {'lot_auto': lotWithCounter},
      );
      final counters = engine.extractCounterKeys(
        [barcode],
        computedFields: {'lot_auto': lotWithCounter},
      );
      expect(fields, containsAll(['lot_auto', 'urun_kodu']));
      expect(counters, equals({'sira'}));

      final resolved = engine.evaluate(
        barcode.data,
        fields: const {'urun_kodu': 'RM035'},
        counterValues: const {'sira': '03'},
        computedFields: {'lot_auto': lotWithCounter},
        now: DateTime(2026, 12, 30),
      );
      expect(resolved, equals('(10)261203503'));
    });

    test('BaseTemplate JSON round-trip preserves computedFields', () {
      final now = DateTime.utc(2026, 12, 30);
      final base = BaseTemplate(
        id: 'base_1',
        name: 'Test',
        media: const MediaSpec(widthUm: 80000, heightUm: 80000),
        elements: const {},
        elementOrder: const [],
        computedFields: {'lot_no': lotDef},
        createdAt: now,
        updatedAt: now,
      );
      final decoded = BaseTemplate.fromJson(base.toJson());
      expect(decoded.computedFields['lot_no'], equals(lotDef));
    });

    test('supports separator and ignoreEmptyValues toggle', () {
      final withSepIgnore = ComputedFieldDefinition(
        key: 'code',
        separator: '-',
        ignoreEmptyValues: true,
        parts: const [
          ComputedFieldPart(source: ComputedPartSource.variable, value: 'a'),
          ComputedFieldPart(source: ComputedPartSource.variable, value: 'b'),
          ComputedFieldPart(source: ComputedPartSource.variable, value: 'c'),
        ],
      );
      expect(
        engine.evaluateComputedField(
          withSepIgnore,
          fields: const {'a': '26', 'b': '', 'c': '03'},
        ),
        equals('26-03'),
      );

      final withSepKeep = withSepIgnore.copyWith(ignoreEmptyValues: false);
      expect(
        engine.evaluateComputedField(
          withSepKeep,
          fields: const {'a': '26', 'b': '', 'c': '03'},
        ),
        equals('26--03'),
      );
    });
  });
}
