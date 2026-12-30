/// Pure-Dart vector PDF & multi-up A4 sheet compiler (`pdf` + `barcode`).
library;

import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:barcode/barcode.dart' as bc;
import 'package:mta_core_contracts/mta_core_contracts.dart';
import 'package:mta_label_domain/mta_label_domain.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

/// SOLID [PrinterCompiler] generating crisp vector PDFs for both single roll
/// labels and multi-up A4 / Letter sheets.
class PdfPrinterCompiler implements PrinterCompiler {
  const PdfPrinterCompiler({this.unicodeTtfBytes});

  /// Optional TTF font bytes supporting full Turkish Unicode glyphs (`ğüşiöç`).
  final Uint8List? unicodeTtfBytes;

  @override
  String get protocolId => KnownProtocols.pdf;

  @override
  PrinterCapabilities get capabilities => const PrinterCapabilities(
    protocolId: KnownProtocols.pdf,
    displayName: 'PDF / Çoklu A4 Sayfa',
    fileExtension: 'pdf',
    mimeType: 'application/pdf',
    nativeSymbologies: {
      BarcodeSymbology.code128,
      BarcodeSymbology.gs1128,
      BarcodeSymbology.ean13,
      BarcodeSymbology.qrCode,
      BarcodeSymbology.dataMatrix,
      BarcodeSymbology.pdf417,
      BarcodeSymbology.code39,
      BarcodeSymbology.itf,
    },
    supportsNativeUtf8Turkish: true,
    supportsStatusQuery: false,
  );

  @override
  Future<CompiledPrintPayload> compile(
    ResolvedLabel rawLabel,
    PrinterProfile printer, {
    CompileOptions options = const CompileOptions(),
  }) async {
    final label = rawLabel.media.isMultiUpSheet
        ? rawLabel
        : orientResolvedLabel(rawLabel);
    final doc = pw.Document(title: label.templateName);
    final ttfFont = unicodeTtfBytes != null
        ? pw.Font.ttf(ByteData.sublistView(unicodeTtfBytes!))
        : null;
    final media = label.media;
    final copies = math.max(1, label.copies);

    if (media.isMultiUpSheet) {
      final pageW = _umToPt(media.sheetPageWidthUm!);
      final pageH = _umToPt(media.sheetPageHeightUm!);
      final perPage = math.max(1, media.columns * media.rows);
      final totalPages = (copies / perPage).ceil();
      var remaining = copies;

      for (var p = 0; p < totalPages; p++) {
        final onThisPage = math.min(perPage, remaining);
        remaining -= onThisPage;
        doc.addPage(
          pw.Page(
            pageFormat: PdfPageFormat(pageW, pageH),
            margin: pw.EdgeInsets.zero,
            build: (_) {
              final children = <pw.Widget>[];
              for (var idx = 0; idx < onThisPage; idx++) {
                final row = idx ~/ media.columns;
                final col = idx % media.columns;
                final leftUm =
                    media.sheetMarginLeftUm +
                    col * (media.widthUm + media.horizontalGapUm);
                final topUm =
                    media.sheetMarginTopUm +
                    row * (media.heightUm + media.verticalGapUm);
                children.add(
                  pw.Positioned(
                    left: _umToPt(leftUm),
                    top: _umToPt(topUm),
                    child: _buildSingleLabelWidget(label, ttfFont),
                  ),
                );
              }
              return pw.Stack(children: children);
            },
          ),
        );
      }
    } else {
      final pageFormat = PdfPageFormat(
        _umToPt(media.widthUm),
        _umToPt(media.heightUm),
      );
      for (var c = 0; c < copies; c++) {
        doc.addPage(
          pw.Page(
            pageFormat: pageFormat,
            margin: pw.EdgeInsets.zero,
            build: (_) => _buildSingleLabelWidget(label, ttfFont),
          ),
        );
      }
    }

    final bytes = await doc.save();
    return CompiledPrintPayload(
      protocolId: protocolId,
      bytes: bytes,
      mimeType: capabilities.mimeType,
      fileExtension: capabilities.fileExtension,
    );
  }

  @override
  Uint8List? buildStatusQueryCommand() => null;

  @override
  PrinterHealthState parseStatusResponse(Uint8List rawBytes) =>
      PrinterHealthState.unknown;

  pw.Widget _buildSingleLabelWidget(ResolvedLabel label, pw.Font? font) {
    final wPt = _umToPt(label.media.widthUm);
    final hPt = _umToPt(label.media.heightUm);
    final children = <pw.Widget>[];

    for (final el in label.elements) {
      final widget = _buildElement(el, font);
      if (widget == null) continue;
      children.add(
        pw.Positioned(
          left: _umToPt(el.xUm),
          top: _umToPt(el.yUm),
          child: pw.SizedBox(
            width: _umToPt(math.max(1000, el.widthUm)),
            height: _umToPt(math.max(1000, el.heightUm)),
            child: el.rotationDegrees == 0.0
                ? widget
                : pw.Transform.rotate(
                    angle: -el.rotationDegrees * math.pi / 180.0,
                    child: widget,
                  ),
          ),
        ),
      );
    }

    return pw.Container(
      width: wPt,
      height: hPt,
      color: PdfColors.white,
      child: pw.Stack(children: children),
    );
  }

  pw.Widget? _buildElement(ResolvedElement el, pw.Font? font) {
    switch (el) {
      case ResolvedText():
        final align = switch (el.alignment) {
          TextAlignment.left => pw.TextAlign.left,
          TextAlignment.center => pw.TextAlign.center,
          TextAlignment.right => pw.TextAlign.right,
        };
        return pw.Container(
          color: el.invertColors ? PdfColors.black : null,
          child: pw.Text(
            el.text,
            textAlign: align,
            maxLines: el.maxLines,
            style: pw.TextStyle(
              font: font,
              fontSize: el.fontSizePt,
              fontWeight: el.bold ? pw.FontWeight.bold : pw.FontWeight.normal,
              fontStyle: el.italic ? pw.FontStyle.italic : pw.FontStyle.normal,
              color: el.invertColors ? PdfColors.white : PdfColors.black,
            ),
          ),
        );

      case ResolvedBarcode():
        final barcode = _mapBarcode(el.symbology);
        final data = el.symbology == BarcodeSymbology.ean13
            ? el.data.replaceAll(RegExp(r'\D'), '').padRight(12, '0').substring(0, 12)
            : el.data;
        if (data.isEmpty) return null;
        final drawHri = el.showHumanReadable && !el.symbology.is2D;
        if (!drawHri) {
          return pw.BarcodeWidget(
            barcode: barcode,
            data: data,
            drawText: false,
          );
        }
        final hriPt = el.humanReadableFontSizePt ?? 8.0;
        final hriAlign = switch (el.humanReadableAlignment) {
          TextAlignment.left => pw.TextAlign.left,
          TextAlignment.center => pw.TextAlign.center,
          TextAlignment.right => pw.TextAlign.right,
        };
        return pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.stretch,
          children: [
            pw.Expanded(
              child: pw.BarcodeWidget(
                barcode: barcode,
                data: data,
                drawText: false,
              ),
            ),
            pw.SizedBox(height: 1.5),
            pw.Text(
              data,
              textAlign: hriAlign,
              maxLines: 1,
              style: pw.TextStyle(
                font: font,
                fontSize: hriPt,
                fontWeight: el.humanReadableBold
                    ? pw.FontWeight.bold
                    : pw.FontWeight.normal,
              ),
            ),
          ],
        );

      case ResolvedShape():
        final stroke = _umToPt(math.max(200, el.strokeWidthUm));
        switch (el.shapeKind) {
          case ShapeKind.rectangle:
            return pw.Container(
              decoration: pw.BoxDecoration(
                color: el.filled ? PdfColors.black : null,
                border: el.filled
                    ? null
                    : pw.Border.all(color: PdfColors.black, width: stroke),
                borderRadius: el.cornerRadiusUm > 0
                    ? pw.BorderRadius.circular(_umToPt(el.cornerRadiusUm))
                    : null,
              ),
            );
          case ShapeKind.line:
            return pw.Container(color: PdfColors.black);
          case ShapeKind.ellipse:
            return pw.Container(
              decoration: pw.BoxDecoration(
                shape: pw.BoxShape.circle,
                color: el.filled ? PdfColors.black : null,
                border: el.filled
                    ? null
                    : pw.Border.all(color: PdfColors.black, width: stroke),
              ),
            );
        }

      case ResolvedImage():
        if (el.base64Data.isEmpty) return null;
        final raw = base64Decode(el.base64Data);
        return pw.Image(pw.MemoryImage(raw), fit: pw.BoxFit.fill);

      case ResolvedTable():
        if (el.rows <= 0 || el.columns <= 0) return null;
        final borderW = _umToPt(math.max(200, el.borderWidthUm));
        return pw.Table(
          border: pw.TableBorder.all(color: PdfColors.black, width: borderW),
          children: [
            for (var r = 0; r < el.rows; r++)
              pw.TableRow(
                children: [
                  for (var c = 0; c < el.columns; c++)
                    pw.Padding(
                      padding: const pw.EdgeInsets.all(2),
                      child: pw.Text(
                        (r < el.cellData.length && c < el.cellData[r].length)
                            ? el.cellData[r][c]
                            : '',
                        style: pw.TextStyle(font: font, fontSize: el.fontSizePt),
                      ),
                    ),
                ],
              ),
          ],
        );
    }
  }

  bc.Barcode _mapBarcode(BarcodeSymbology symbology) => switch (symbology) {
    BarcodeSymbology.code128 => bc.Barcode.code128(),
    BarcodeSymbology.gs1128 => bc.Barcode.gs128(),
    BarcodeSymbology.ean13 => bc.Barcode.ean13(),
    BarcodeSymbology.qrCode => bc.Barcode.qrCode(),
    BarcodeSymbology.dataMatrix => bc.Barcode.dataMatrix(),
    BarcodeSymbology.pdf417 => bc.Barcode.pdf417(),
    BarcodeSymbology.code39 => bc.Barcode.code39(),
    BarcodeSymbology.itf => bc.Barcode.itf(),
  };

  double _umToPt(int um) => DotConverter.umToPt(um);
}
