import 'dart:convert';

import 'package:mta_compiler_pdf/mta_compiler_pdf.dart';
import 'package:mta_label_domain/mta_label_domain.dart';
import 'package:test/test.dart';

void main() {
  final pdfProfile = PrinterProfile(
    id: 'p-pdf',
    name: 'PDF Export',
    model: 'Virtual PDF',
    protocolId: KnownProtocols.pdf,
    transportType: KnownTransports.download,
    host: '',
    dpi: 300,
    maxWidthUm: 210000,
    updatedAt: DateTime.utc(2026, 12, 28),
  );

  test('compiles single roll label and multi-up A4 sheet to valid PDF', () async {
    const compiler = PdfPrinterCompiler();

    final rollLabel = ResolvedLabel(
      media: const MediaSpec(widthUm: 100000, heightUm: 50000),
      copies: 2,
      templateName: 'Roll Test',
      elements: const [
        ResolvedText(
          id: 't1',
          xUm: 5000,
          yUm: 5000,
          widthUm: 90000,
          heightUm: 10000,
          rotation: LabelRotation.deg0,
          text: 'MTA Label Test',
          fontFamily: 'Helvetica',
          fontSizePt: 12,
          bold: true,
          italic: false,
          alignment: TextAlignment.left,
          wordWrap: true,
          maxLines: 2,
          invertColors: false,
        ),
        ResolvedBarcode(
          id: 'b1',
          xUm: 5000,
          yUm: 20000,
          widthUm: 60000,
          heightUm: 20000,
          rotation: LabelRotation.deg0,
          symbology: BarcodeSymbology.code128,
          data: 'MTA-12345',
          showHumanReadable: true,
          moduleWidthDots: 2,
          qrErrorCorrection: QrErrorCorrection.medium,
        ),
      ],
    );

    final rollOut = await compiler.compile(rollLabel, pdfProfile);
    expect(utf8.decode(rollOut.bytes.sublist(0, 5)), equals('%PDF-'));
    expect(rollOut.mimeType, equals('application/pdf'));

    final sheetLabel = ResolvedLabel(
      media: const MediaSpec(
        widthUm: 95000,
        heightUm: 50000,
        columns: 2,
        rows: 5,
        sheetPageWidthUm: 210000,
        sheetPageHeightUm: 297000,
        sheetMarginLeftUm: 8000,
        sheetMarginTopUm: 12000,
      ),
      copies: 12, // spills across 2 A4 pages (10 + 2)
      templateName: 'A4 Sheet Test',
      elements: rollLabel.elements,
    );

    final sheetOut = await compiler.compile(sheetLabel, pdfProfile);
    expect(utf8.decode(sheetOut.bytes.sublist(0, 5)), equals('%PDF-'));
    expect(sheetOut.bytes.length, greaterThan(500));
  });
}
