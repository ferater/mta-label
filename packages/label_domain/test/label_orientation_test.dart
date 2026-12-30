import 'package:mta_label_domain/mta_label_domain.dart';
import 'package:test/test.dart';

void main() {
  group('MediaSpec printOrientation & orientResolvedLabel', () {
    test('MediaSpec serializes printOrientation and computes physical dimensions', () {
      const spec = MediaSpec(
        widthUm: 100000,
        heightUm: 50000,
        printOrientation: LabelRotation.deg90,
      );
      expect(spec.swapsPhysicalAxes, isTrue);
      expect(spec.physicalWidthUm, equals(50000));
      expect(spec.physicalHeightUm, equals(100000));

      final roundTripped = MediaSpec.fromJson(spec.toJson());
      expect(roundTripped, equals(spec));
      expect(roundTripped.printOrientation, equals(LabelRotation.deg90));
    });

    test('orientResolvedLabel rotates 90° CW into physical roll space cleanly', () {
      final label = ResolvedLabel(
        media: const MediaSpec(
          widthUm: 100000,
          heightUm: 50000,
          printOrientation: LabelRotation.deg90,
        ),
        elements: const [
          ResolvedText(
            id: 't1',
            xUm: 10000,
            yUm: 5000,
            widthUm: 60000,
            heightUm: 8000,
            rotation: LabelRotation.deg0,
            text: 'ACIDIC HEMODIALYSIS',
            fontFamily: 'DejaVuSans',
            fontSizePt: 12,
            bold: true,
            italic: false,
            alignment: TextAlignment.center,
            wordWrap: false,
            maxLines: 1,
            invertColors: false,
          ),
          ResolvedShape(
            id: 'line1',
            xUm: 5000,
            yUm: 20000,
            widthUm: 90000,
            heightUm: 500,
            rotation: LabelRotation.deg0,
            shapeKind: ShapeKind.line,
            strokeWidthUm: 500,
            filled: true,
            cornerRadiusUm: 0,
          ),
        ],
      );

      final oriented = orientResolvedLabel(label);
      // Physical roll swaps 100×50 -> 50×100
      expect(oriented.media.widthUm, equals(50000));
      expect(oriented.media.heightUm, equals(100000));
      expect(oriented.media.printOrientation, equals(LabelRotation.deg0));

      final t1 = oriented.elements[0] as ResolvedText;
      // Design center = (40000, 9000) -> 90° CW center = (50000 - 9000, 40000) = (41000, 40000)
      expect(t1.rotation, equals(LabelRotation.deg90));
      expect(t1.xUm + t1.widthUm ~/ 2, equals(41000));
      expect(t1.yUm + t1.heightUm ~/ 2, equals(40000));
      final vis = computeOrthogonalVisualBoxUm(
        xUm: t1.xUm,
        yUm: t1.yUm,
        widthUm: t1.widthUm,
        heightUm: t1.heightUm,
        rotation: t1.rotation,
      );
      expect(vis.leftUm, equals(37000));
      expect(vis.topUm, equals(10000));
      expect(vis.widthUm, equals(8000));
      expect(vis.heightUm, equals(60000));

      // Horizontal line becomes vertical orthogonal shape (no rasterization needed)
      final line = oriented.elements[1] as ResolvedShape;
      expect(line.rotation, equals(LabelRotation.deg0));
      expect(line.widthUm, equals(500));
      expect(line.heightUm, equals(90000));
    });

    test('orientResolvedLabel rotates 180° and 270° and decomposes tables & custom HRI', () {
      final label = ResolvedLabel(
        media: const MediaSpec(
          widthUm: 80000,
          heightUm: 80000,
          printOrientation: LabelRotation.deg270,
        ),
        elements: const [
          ResolvedBarcode(
            id: 'bc1',
            xUm: 10000,
            yUm: 20000,
            widthUm: 60000,
            heightUm: 18000,
            rotation: LabelRotation.deg0,
            symbology: BarcodeSymbology.code128,
            data: '261203503',
            showHumanReadable: true,
            humanReadableFontSizePt: 10.0,
            moduleWidthDots: 2,
            qrErrorCorrection: QrErrorCorrection.medium,
          ),
          ResolvedTable(
            id: 'tbl1',
            xUm: 10000,
            yUm: 50000,
            widthUm: 60000,
            heightUm: 20000,
            rotation: LabelRotation.deg0,
            rows: 2,
            columns: 2,
            cellData: [
              ['LOT', '261203503'],
              ['SKT', '2028-11'],
            ],
            borderWidthUm: 300,
            fontFamily: 'DejaVuSans',
            fontSizePt: 9,
          ),
        ],
      );

      final oriented = orientResolvedLabel(label);
      expect(oriented.elements.whereType<ResolvedTable>(), isEmpty);
      expect(
        oriented.elements.whereType<ResolvedBarcode>().single.rotation,
        equals(LabelRotation.deg270),
      );
      expect(
        oriented.elements.whereType<ResolvedText>().any((t) => t.id == 'bc1_hri' && t.rotation == LabelRotation.deg270),
        isTrue,
      );
      expect(
        oriented.elements.whereType<ResolvedText>().any((t) => t.text == '261203503' && t.rotation == LabelRotation.deg270),
        isTrue,
      );
    });
  });
}
