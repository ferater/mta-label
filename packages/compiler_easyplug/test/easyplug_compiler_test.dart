import 'dart:convert';
import 'dart:typed_data';

import 'package:mta_compiler_easyplug/mta_compiler_easyplug.dart';
import 'package:mta_core_contracts/mta_core_contracts.dart';
import 'package:mta_label_domain/mta_label_domain.dart';
import 'package:mta_label_raster/mta_label_raster.dart';
import 'package:test/test.dart';

void main() {
  final alx924 = PrinterProfile.alx924Preset(
    id: 'p-alx',
    name: 'Novexx ALX 924',
    host: '192.168.1.40',
    updatedAt: DateTime.utc(2026, 12, 28),
  );

  final label = ResolvedLabel(
    media: const MediaSpec(widthUm: 100000, heightUm: 50000),
    copies: 5,
    elements: const [
      ResolvedText(
        id: 't-ascii',
        xUm: 10000,
        yUm: 5000,
        widthUm: 60000,
        heightUm: 10000,
        rotation: LabelRotation.deg0,
        text: 'LOT #42',
        fontFamily: 'DejaVuSans',
        fontSizePt: 12,
        bold: true,
        italic: false,
        alignment: TextAlignment.left,
        wordWrap: false,
        maxLines: 1,
        invertColors: false,
      ),
      ResolvedText(
        id: 't-tr',
        xUm: 10000,
        yUm: 16000,
        widthUm: 60000,
        heightUm: 10000,
        rotation: LabelRotation.deg0,
        text: 'Çiğ Köfte 500g',
        fontFamily: 'DejaVuSans',
        fontSizePt: 12,
        bold: false,
        italic: false,
        alignment: TextAlignment.left,
        wordWrap: false,
        maxLines: 1,
        invertColors: false,
      ),
      ResolvedBarcode(
        id: 'b-gs1',
        xUm: 10000,
        yUm: 28000,
        widthUm: 70000,
        heightUm: 15000,
        rotation: LabelRotation.deg0,
        symbology: BarcodeSymbology.gs1128,
        data: '(01)08690000000012(10)LOT42(17)261231',
        showHumanReadable: true,
        moduleWidthDots: 3,
        qrErrorCorrection: QrErrorCorrection.medium,
      ),
      ResolvedBarcode(
        id: 'b-qr',
        xUm: 82000,
        yUm: 10000,
        widthUm: 15000,
        heightUm: 15000,
        rotation: LabelRotation.deg0,
        symbology: BarcodeSymbology.qrCode,
        data: 'SKU-001',
        showHumanReadable: false,
        moduleWidthDots: 4,
        qrErrorCorrection: QrErrorCorrection.high,
      ),
      ResolvedBarcode(
        id: 'b-dm',
        xUm: 82000,
        yUm: 30000,
        widthUm: 15000,
        heightUm: 15000,
        rotation: LabelRotation.deg0,
        symbology: BarcodeSymbology.dataMatrix,
        data: 'DM-DATA',
        showHumanReadable: false,
        moduleWidthDots: 6,
        qrErrorCorrection: QrErrorCorrection.medium,
      ),
    ],
  );

  test('compiles Easy Plug verbatim per EasyPlug_04N_0616_En.pdf', () async {
    const compiler = EasyPlugPrinterCompiler();
    final payload = await compiler.compile(
      label,
      alx924,
      options: CompileOptions(textRasterizer: LibGfxTextRasterizer()),
    );
    final raw = latin1.decode(payload.bytes);

    expect(raw, startsWith('#!A1\r\n#N13\r\n#IMS100.00/50.00\r\n#ERN\r\n'));
    // Bottom-left Y = 50 - 5 - 10 = 35.00 mm; '#' escaped as '##'
    expect(raw, contains('#T10.00#J35.00#YN100/0B/50///LOT ##42#G'));
    // Smart Hybrid Turkish text emitted via #YIB
    expect(raw, contains('#T10.00#J24.00#YIB'));
    // GS1-128 (#YB15) with parenthesized B mode + <FNC1> after variable AI (10)
    expect(
      raw,
      contains('#T10.00#J7.00#YB15/0MB/15/3///(01)08690000000012(10)LOT42<FNC1>(17)261231#G'),
    );
    // QR Code (#FD + #SQR + #T#J + #VW) — auto-scaled to fit 15×15 mm at 300 DPI (8 dots/mod)
    expect(raw, contains('#SQR2/HA/8///#G'));
    expect(raw, contains('#VW/L/"SKU-001"#G'));
    // DataMatrix (#IDM5) — auto-scaled to fit 15×15 mm at 300 DPI (12 dots/mod)
    expect(raw, contains('#T82.00#J5.00#IDM5/0/12///DM-DATA#G'));
    expect(raw, endsWith('#Q5/\r\n'));
  });

  test('parses Group H 40-char #!X0 status response', () {
    const compiler = EasyPlugPrinterCompiler();
    expect(utf8.decode(compiler.buildStatusQueryCommand()), equals('#!X0'));
    expect(
      compiler.parseStatusResponse(
        Uint8List.fromList(utf8.encode('S0000A100M000000F065536KV6.37           ')),
      ),
      equals(PrinterHealthState.ready),
    );
    expect(
      compiler.parseStatusResponse(
        Uint8List.fromList(utf8.encode('S0000A102M000012F065536KV6.37           ')),
      ),
      equals(PrinterHealthState.printing),
    );
    expect(
      compiler.parseStatusResponse(
        Uint8List.fromList(utf8.encode('S5001A110M000005F065536KV6.37           ')),
      ),
      equals(PrinterHealthState.outOfPaper),
    );
  });

  test('emits native D<deg> on #YN for free-rotated ASCII text and #YIB for rotated shape', () async {
    const compiler = EasyPlugPrinterCompiler();
    final rotated = ResolvedLabel(
      media: const MediaSpec(widthUm: 100000, heightUm: 50000),
      elements: const [
        ResolvedText(
          id: 't-rot',
          xUm: 20000,
          yUm: 15000,
          widthUm: 30000,
          heightUm: 8000,
          rotation: LabelRotation.deg0,
          rotationDegrees: 45,
          text: 'ANGLE45',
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
          yUm: 15000,
          widthUm: 20000,
          heightUm: 10000,
          rotation: LabelRotation.deg0,
          rotationDegrees: 30,
          shapeKind: ShapeKind.rectangle,
          strokeWidthUm: 400,
          filled: false,
          cornerRadiusUm: 0,
        ),
      ],
    );
    final payload = await compiler.compile(rotated, alx924);
    final raw = latin1.decode(payload.bytes);
    expect(raw, contains('#YN100/D45/50///ANGLE45#G'));
    expect(raw, contains('#YIB'));
  });
}
