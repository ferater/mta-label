import 'dart:convert';
import 'dart:typed_data';

import 'package:mta_compiler_zpl/mta_compiler_zpl.dart';
import 'package:mta_core_contracts/mta_core_contracts.dart';
import 'package:mta_label_domain/mta_label_domain.dart';
import 'package:mta_label_raster/mta_label_raster.dart';
import 'package:test/test.dart';

void main() {
  final printer = PrinterProfile.gainschaGa2408tPreset(
    id: 'p1',
    name: 'GA-2408T ZPL',
    host: '192.168.1.20',
    protocolId: KnownProtocols.zpl,
    updatedAt: DateTime.utc(2026, 12, 28),
  );

  final sampleLabel = ResolvedLabel(
    media: const MediaSpec(widthUm: 100000, heightUm: 50000),
    copies: 2,
    elements: const [
      ResolvedText(
        id: 't1',
        xUm: 5000,
        yUm: 4000,
        widthUm: 80000,
        heightUm: 10000,
        rotation: LabelRotation.deg0,
        text: 'Ürün: Çiğ Köfte',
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
        widthUm: 80000,
        heightUm: 20000,
        rotation: LabelRotation.deg0,
        symbology: BarcodeSymbology.gs1128,
        data: '(01)08690000000012(10)LOT42(17)261231',
        showHumanReadable: true,
        moduleWidthDots: 2,
        qrErrorCorrection: QrErrorCorrection.medium,
      ),
      ResolvedBarcode(
        id: 'b2',
        xUm: 80000,
        yUm: 18000,
        widthUm: 18000,
        heightUm: 18000,
        rotation: LabelRotation.deg0,
        symbology: BarcodeSymbology.qrCode,
        data: 'https://mta.example/p/1',
        showHumanReadable: false,
        moduleWidthDots: 4,
        qrErrorCorrection: QrErrorCorrection.quartile,
      ),
    ],
  );

  test('compiles ZPL II with Smart Hybrid Turkish ^GFA and GS1-128 >8 FNC1', () async {
    const compiler = ZplPrinterCompiler();
    final payload = await compiler.compile(
      sampleLabel,
      printer,
      options: CompileOptions(textRasterizer: LibGfxTextRasterizer()),
    );
    final zpl = utf8.decode(payload.bytes);

    expect(zpl, startsWith('^XA'));
    expect(zpl, contains('^CI28'));
    expect(zpl, contains('^GFA,')); // Smart Hybrid rasterized Turkish text!
    expect(zpl, contains('^BCN,'));
    expect(zpl, contains('^FD>8010869000000001210LOT42>817261231^FS'));
    expect(zpl, contains('^BQN,2,4,Q^FDQA,https://mta.example/p/1^FS'));
    expect(zpl, contains('^PQ2,0,1,Y'));
    expect(zpl.trim(), endsWith('^XZ'));
  });

  test('uses native ^A@ when residentUnicodeFontName is configured', () async {
    const compiler = ZplPrinterCompiler();
    final withFont = printer.copyWith(
      residentUnicodeFontName: 'E:TT0003M_.TTF',
    );
    final payload = await compiler.compile(sampleLabel, withFont);
    final zpl = utf8.decode(payload.bytes);
    expect(zpl, contains('^A@N,'));
    expect(zpl, contains('E:TT0003M_.TTF'));
    expect(zpl, contains('^FDÜrün: Çiğ Köfte^FS'));
  });

  test('parses ~HS status response', () {
    const compiler = ZplPrinterCompiler();
    final outOfPaper = Uint8List.fromList(utf8.encode('\x02030,1,0,0445,000,0,0,0\x03\r\n'));
    expect(compiler.parseStatusResponse(outOfPaper), equals(PrinterHealthState.outOfPaper));
  });

  test('rasterizes free-rotated ASCII text and shape to ^GFA', () async {
    const compiler = ZplPrinterCompiler();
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
          rotationDegrees: 35,
          text: 'ROTATED',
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
      printer,
      options: CompileOptions(textRasterizer: LibGfxTextRasterizer()),
    );
    final zpl = utf8.decode(payload.bytes);
    expect(RegExp(r'\^GFA,').allMatches(zpl).length, equals(2));
  });
}
