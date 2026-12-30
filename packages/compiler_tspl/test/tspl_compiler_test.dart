import 'dart:convert';
import 'dart:typed_data';

import 'package:mta_compiler_tspl/mta_compiler_tspl.dart';
import 'package:mta_core_contracts/mta_core_contracts.dart';
import 'package:mta_label_domain/mta_label_domain.dart';
import 'package:mta_label_raster/mta_label_raster.dart';
import 'package:test/test.dart';

void main() {
  final ga2408t = PrinterProfile.gainschaGa2408tPreset(
    id: 'p-ga',
    name: 'Gainscha GA-2408T',
    host: '192.168.1.30',
    updatedAt: DateTime.utc(2026, 12, 28),
  );

  final label = ResolvedLabel(
    media: const MediaSpec(widthUm: 100000, heightUm: 50000, gapUm: 3000),
    copies: 3,
    elements: const [
      ResolvedText(
        id: 't1',
        xUm: 5000,
        yUm: 4000,
        widthUm: 60000,
        heightUm: 10000,
        rotation: LabelRotation.deg0,
        text: 'Şekerpare 500g',
        fontFamily: 'DejaVuSans',
        fontSizePt: 12,
        bold: false,
        italic: false,
        alignment: TextAlignment.left,
        wordWrap: true,
        maxLines: 2,
        invertColors: false,
      ),
      ResolvedBarcode(
        id: 'b1',
        xUm: 5000,
        yUm: 18000,
        widthUm: 70000,
        heightUm: 18000,
        rotation: LabelRotation.deg0,
        symbology: BarcodeSymbology.gs1128,
        data: '(01)08690000000012(10)LOT42(17)261231',
        showHumanReadable: true,
        moduleWidthDots: 2,
        qrErrorCorrection: QrErrorCorrection.medium,
      ),
      ResolvedShape(
        id: 's1',
        xUm: 2000,
        yUm: 2000,
        widthUm: 96000,
        heightUm: 46000,
        rotation: LabelRotation.deg0,
        shapeKind: ShapeKind.rectangle,
        strokeWidthUm: 400,
        filled: false,
        cornerRadiusUm: 0,
      ),
    ],
  );

  test('compiles TSPL2 with BITMAP for Turkish text, GS1 !102, and BOX end-coords', () async {
    const compiler = TsplPrinterCompiler();
    final payload = await compiler.compile(
      label,
      ga2408t,
      options: CompileOptions(textRasterizer: LibGfxTextRasterizer()),
    );
    final rawLatin = latin1.decode(payload.bytes);

    expect(rawLatin, contains('SIZE 100 mm, 50 mm'));
    expect(rawLatin, contains('GAP 3 mm, 0 mm'));
    expect(rawLatin, contains('CODEPAGE 1254'));
    expect(rawLatin, contains('BITMAP '));
    expect(
      rawLatin,
      contains('"!102010869000000001210LOT42!10217261231"'),
    );
    expect(rawLatin, contains('BOX 16,16,783,384,3'));
    expect(rawLatin, contains('PRINT 1,3'));
  });

  test('uses point scale (pt) for TSPL2 scalable font "0" (not dot height)', () async {
    const compiler = TsplPrinterCompiler();
    final asciiLabel = ResolvedLabel(
      media: const MediaSpec(widthUm: 80000, heightUm: 80000),
      elements: const [
        ResolvedText(
          id: 't-sku',
          xUm: 30000,
          yUm: 56000,
          widthUm: 44000,
          heightUm: 8000,
          rotation: LabelRotation.deg0,
          text: 'SKU: URN-001',
          fontFamily: 'DejaVuSans',
          fontSizePt: 10,
          bold: false,
          italic: false,
          alignment: TextAlignment.left,
          wordWrap: false,
          maxLines: 1,
          invertColors: false,
        ),
      ],
    );
    final payload = await compiler.compile(asciiLabel, ga2408t);
    final tspl = latin1.decode(payload.bytes);
    expect(tspl, contains('TEXT 240,448,"0",0,10,10,"SKU: URN-001"'));
  });

  test('decodes <ESC>!? status bitmask accurately', () {
    const compiler = TsplPrinterCompiler();
    expect(compiler.buildStatusQueryCommand(), equals([0x1B, 0x21, 0x3F]));
    expect(
      compiler.parseStatusResponse(Uint8List.fromList([0x00])),
      equals(PrinterHealthState.ready),
    );
    expect(
      compiler.parseStatusResponse(Uint8List.fromList([0x01])),
      equals(PrinterHealthState.headOpen),
    );
    expect(
      compiler.parseStatusResponse(Uint8List.fromList([0x04])),
      equals(PrinterHealthState.outOfPaper),
    );
    expect(
      compiler.parseStatusResponse(Uint8List.fromList([0x08])),
      equals(PrinterHealthState.outOfRibbon),
    );
    expect(
      compiler.parseStatusResponse(Uint8List.fromList([0x20])),
      equals(PrinterHealthState.printing),
    );
  });

  test('rasterizes free-rotated ASCII text and shape to BITMAP', () async {
    const compiler = TsplPrinterCompiler();
    final rotated = ResolvedLabel(
      media: const MediaSpec(widthUm: 80000, heightUm: 80000),
      elements: const [
        ResolvedText(
          id: 't-rot',
          xUm: 20000,
          yUm: 20000,
          widthUm: 30000,
          heightUm: 8000,
          rotation: LabelRotation.deg0,
          rotationDegrees: 30,
          text: 'ANGLE30',
          fontFamily: 'DejaVuSans',
          fontSizePt: 12,
          bold: false,
          italic: false,
          alignment: TextAlignment.left,
          wordWrap: false,
          maxLines: 1,
          invertColors: false,
        ),
        ResolvedShape(
          id: 's-rot',
          xUm: 20000,
          yUm: 20000,
          widthUm: 20000,
          heightUm: 10000,
          rotation: LabelRotation.deg0,
          rotationDegrees: 45,
          shapeKind: ShapeKind.rectangle,
          strokeWidthUm: 400,
          filled: false,
          cornerRadiusUm: 0,
        ),
      ],
    );
    final payload = await compiler.compile(
      rotated,
      ga2408t,
      options: CompileOptions(textRasterizer: LibGfxTextRasterizer()),
    );
    final rawLatin = latin1.decode(payload.bytes);
    expect(RegExp(r'BITMAP ').allMatches(rawLatin).length, equals(2));
  });

  test('emits native bars-only BARCODE + custom-size TEXT when HRI font size is customized', () async {
    const compiler = TsplPrinterCompiler();
    final customHriLabel = ResolvedLabel(
      media: const MediaSpec(widthUm: 80000, heightUm: 80000),
      elements: const [
        ResolvedBarcode(
          id: 'bc-hri',
          xUm: 6000,
          yUm: 20000,
          widthUm: 68000,
          heightUm: 20000,
          rotation: LabelRotation.deg0,
          symbology: BarcodeSymbology.code128,
          data: 'ABC-12345',
          showHumanReadable: true,
          humanReadableFontSizePt: 14.0,
          humanReadableBold: true,
          humanReadableAlignment: TextAlignment.center,
          moduleWidthDots: 2,
          qrErrorCorrection: QrErrorCorrection.medium,
        ),
      ],
    );
    final payload = await compiler.compile(customHriLabel, ga2408t);
    final tspl = latin1.decode(payload.bytes);
    // Native HRI turned off (readable=0), followed by 14pt TEXT underneath
    expect(tspl, contains(',0,0,2,4,"ABC-12345"'));
    expect(tspl, contains('TEXT 48,'));
    expect(tspl, contains(',"0",0,14,14,"ABC-12345"'));
  });

  test('rotates whole label 90° CW into swapped physical roll SIZE and rotated anchors', () async {
    const compiler = TsplPrinterCompiler();
    final orientedLabel = ResolvedLabel(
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
        ResolvedBarcode(
          id: 'dm1',
          xUm: 75000,
          yUm: 10000,
          widthUm: 20000,
          heightUm: 20000,
          rotation: LabelRotation.deg0,
          symbology: BarcodeSymbology.dataMatrix,
          data: '261203503',
          showHumanReadable: false,
          moduleWidthDots: 5,
          qrErrorCorrection: QrErrorCorrection.medium,
        ),
      ],
    );
    final payload = await compiler.compile(
      orientedLabel,
      ga2408t,
      options: CompileOptions(textRasterizer: LibGfxTextRasterizer()),
    );
    final tspl = latin1.decode(payload.bytes);
    expect(tspl, contains('SIZE 50 mm, 100 mm'));
    expect(tspl, contains('BITMAP '));
    expect(tspl, contains(',r90,"261203503"'));
  });
}
