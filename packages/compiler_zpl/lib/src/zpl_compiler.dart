/// ZPL II printer language compiler (Zebra & ALX 924 / GA-2408T ZPL emulation).
library;

import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:mta_core_contracts/mta_core_contracts.dart';
import 'package:mta_label_domain/mta_label_domain.dart';
import 'package:mta_label_raster/mta_label_raster.dart';

/// SOLID [PrinterCompiler] generating ZPL II commands (`^XA`..`^XZ`).
class ZplPrinterCompiler implements PrinterCompiler {
  const ZplPrinterCompiler();

  @override
  String get protocolId => KnownProtocols.zpl;

  @override
  PrinterCapabilities get capabilities => const PrinterCapabilities(
    protocolId: KnownProtocols.zpl,
    displayName: 'ZPL II (Zebra / Emülasyon)',
    fileExtension: 'zpl',
    mimeType: 'text/plain; charset=utf-8',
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
    supportsNativeUtf8Turkish: false,
    supportsStatusQuery: true,
  );

  @override
  Future<CompiledPrintPayload> compile(
    ResolvedLabel rawLabel,
    PrinterProfile printer, {
    CompileOptions options = const CompileOptions(),
  }) async {
    final label = orientResolvedLabel(rawLabel);
    final dpi = printer.dpi;
    final widthDots = DotConverter.umToDots(label.media.widthUm, dpi);
    final heightDots = DotConverter.umToDots(label.media.heightUm, dpi);
    final mode = options.overrideTextRenderMode ?? printer.textRenderMode;
    final warnings = <String>[];

    final buf = StringBuffer()
      ..writeln('^XA')
      ..writeln('^PW$widthDots')
      ..writeln('^LL$heightDots')
      ..writeln('^LH0,0')
      ..writeln('^CI28');

    for (final el in label.elements) {
      switch (el) {
        case ResolvedText():
          _emitText(buf, el, printer, mode, options, warnings);
        case ResolvedBarcode():
          _emitBarcode(buf, el, printer, mode, options, warnings);
        case ResolvedShape():
          _emitShape(buf, el, dpi);
        case ResolvedImage():
          _emitImage(buf, el, dpi, options, warnings);
        case ResolvedTable():
          _emitTable(buf, el, printer, mode, options, warnings);
      }
    }

    final copies = label.copies < 1 ? 1 : label.copies;
    buf
      ..writeln('^PQ$copies,0,1,Y')
      ..writeln('^XZ');

    return CompiledPrintPayload(
      protocolId: protocolId,
      bytes: Uint8List.fromList(utf8.encode(buf.toString())),
      mimeType: capabilities.mimeType,
      fileExtension: capabilities.fileExtension,
      warnings: List<String>.unmodifiable(warnings),
    );
  }

  @override
  Uint8List buildStatusQueryCommand() => Uint8List.fromList(utf8.encode('~HS'));

  @override
  PrinterHealthState parseStatusResponse(Uint8List rawBytes) {
    if (rawBytes.isEmpty) return PrinterHealthState.unknown;
    final text = utf8.decode(rawBytes, allowMalformed: true);
    final lines = text.split(RegExp(r'[\r\n]+')).where((l) => l.isNotEmpty).toList();
    if (lines.isEmpty) return PrinterHealthState.unknown;
    final fields = lines.first.replaceAll('\x02', '').replaceAll('\x03', '').split(',');
    if (fields.length >= 3) {
      if (fields[1] == '1') return PrinterHealthState.outOfPaper;
      if (fields[2] == '1') return PrinterHealthState.error;
    }
    if (lines.length >= 2) {
      final line2 = lines[1].replaceAll('\x02', '').replaceAll('\x03', '').split(',');
      if (line2.length >= 4) {
        if (line2[2] == '1') return PrinterHealthState.headOpen;
        if (line2[3] == '1') return PrinterHealthState.outOfRibbon;
      }
    }
    return PrinterHealthState.ready;
  }

  void _emitText(
    StringBuffer buf,
    ResolvedText el,
    PrinterProfile printer,
    TextRenderMode mode,
    CompileOptions options,
    List<String> warnings,
  ) {
    final dpi = printer.dpi;
    final x = DotConverter.umToDots(el.xUm, dpi);
    final y = DotConverter.umToDots(el.yUm, dpi);
    final w = math.max(8, DotConverter.umToDots(el.widthUm, dpi));
    final h = math.max(8, DotConverter.umToDots(el.heightUm, dpi));
    final fontDots = math.max(8, DotConverter.ptToDots(el.fontSizePt, dpi));

    final preRaster = options.preRasterizedElements[el.id];
    if (preRaster != null) {
      _emitGfa(buf, x, y, preRaster);
      return;
    }

    final needsRaster =
        !el.isOrthogonalRotation ||
        mode == TextRenderMode.fullRaster ||
        (mode == TextRenderMode.smartHybrid &&
            containsNonAscii(el.text) &&
            (printer.residentUnicodeFontName == null ||
                printer.residentUnicodeFontName!.isEmpty));

    if (needsRaster && options.textRasterizer != null) {
      final bounds = computeRotatedBounds(
        widthDots: w,
        heightDots: h,
        rotationDegrees: el.rotationDegrees,
        minDimension: 8,
      );
      final bitmap = options.textRasterizer!.rasterizeText(
        TextRasterRequest(
          text: el.text,
          widthDots: w,
          heightDots: h,
          fontSizeDots: fontDots.toDouble(),
          fontFamily: el.fontFamily,
          bold: el.bold,
          alignment: el.alignment,
          invertColors: el.invertColors,
          rotationDegrees: el.rotationDegrees,
          polarity: MonochromeBitPolarity.oneIsBlack,
        ),
      );
      _emitGfa(
        buf,
        math.max(0, x + bounds.offsetXDots),
        math.max(0, y + bounds.offsetYDots),
        bitmap,
      );
      return;
    }

    if (needsRaster && options.textRasterizer == null) {
      warnings.add(
        'ZPL text "${el.id}" requires rasterization (Turkish/non-ASCII or '
        'free rotation ${el.rotationDegrees.toStringAsFixed(0)}°) without '
        'TextRasterizer; falling back to orthogonal ^A0.',
      );
    }

    final rot = _zplOrientation(el.rotation);
    final just = switch (el.alignment) {
      TextAlignment.left => 'L',
      TextAlignment.center => 'C',
      TextAlignment.right => 'R',
    };
    final escaped = _escapeZplData(el.text);

    final vis = computeOrthogonalVisualBoxUm(
      xUm: el.xUm,
      yUm: el.yUm,
      widthUm: el.widthUm,
      heightUm: el.heightUm,
      rotation: el.rotation,
    );
    final foX = math.max(0, DotConverter.umToDots(vis.leftUm, dpi));
    final foY = math.max(0, DotConverter.umToDots(vis.topUm, dpi));

    buf.write('^FO$foX,$foY');
    if (el.invertColors) {
      buf.write('^FR');
    }
    final residentFont = printer.residentUnicodeFontName;
    if (residentFont != null && residentFont.isNotEmpty) {
      buf.write('^A@$rot,$fontDots,$fontDots,$residentFont');
    } else {
      buf.write('^A0$rot,$fontDots,$fontDots');
    }
    if (el.wordWrap) {
      buf.write('^FB$w,${math.max(1, el.maxLines)},0,$just,0');
    }
    buf.writeln('^FD$escaped^FS');
  }

  void _emitBarcode(
    StringBuffer buf,
    ResolvedBarcode el,
    PrinterProfile printer,
    TextRenderMode mode,
    CompileOptions options,
    List<String> warnings,
  ) {
    final dpi = printer.dpi;
    final customHri =
        el.showHumanReadable &&
        !el.symbology.is2D &&
        el.hasCustomHumanReadableStyle;
    final hriPt = el.humanReadableFontSizePt ?? 8.0;
    final hriHeightUm = customHri
        ? math.max(2500, (DotConverter.ptToUm(hriPt) * 1.35).round())
        : 0;
    const hriGapUm = 400;
    final barHeightUm = customHri
        ? math.max(4000, el.heightUm - hriHeightUm - hriGapUm)
        : el.heightUm;
    final h = math.max(16, DotConverter.umToDots(barHeightUm, dpi));
    final rot = _zplOrientation(el.rotation);
    final hri = (el.showHumanReadable && !customHri) ? 'Y' : 'N';
    final modW = el.moduleWidthDots.clamp(1, 10);

    final vis = computeOrthogonalVisualBoxUm(
      xUm: el.xUm,
      yUm: el.yUm,
      widthUm: el.widthUm,
      heightUm: barHeightUm,
      rotation: el.rotation,
    );
    final foX = math.max(0, DotConverter.umToDots(vis.leftUm, dpi));
    final foY = math.max(0, DotConverter.umToDots(vis.topUm, dpi));

    buf.write('^FO$foX,$foY^BY$modW,2,$h');

    switch (el.symbology) {
      case BarcodeSymbology.code128:
        buf.writeln('^BC$rot,$h,$hri,N,N,A^FD${_escapeZplData(el.data)}^FS');
      case BarcodeSymbology.gs1128:
        final parsed = Gs1AiValidator.parse(el.data);
        final payload = parsed.isValid
            ? parsed.encodeWithFnc1(fnc1Token: '>8', leadingFnc1: true)
            : '>8${_escapeZplData(el.data)}';
        if (!parsed.isValid) {
          warnings.add('GS1-128 "${el.id}": ${parsed.errors.join('; ')}');
        }
        buf.writeln('^BC$rot,$h,$hri,N,N,U^FD$payload^FS');
      case BarcodeSymbology.ean13:
        final digits = el.data.replaceAll(RegExp(r'\D'), '');
        final eanData = digits.length >= 12 ? digits.substring(0, 12) : digits;
        buf.writeln('^BE$rot,$h,$hri,N^FD$eanData^FS');
      case BarcodeSymbology.qrCode:
        final ecc = el.qrErrorCorrection.code;
        final mag = compute2dModuleSizeDots(
          symbology: BarcodeSymbology.qrCode,
          data: el.data,
          widthUm: el.widthUm,
          heightUm: el.heightUm,
          dpi: dpi,
          qrErrorCorrection: el.qrErrorCorrection,
          minDots: 2,
          maxDots: 10,
        );
        buf.writeln('^BQ$rot,2,$mag,$ecc^FD${ecc}A,${_escapeZplData(el.data)}^FS');
      case BarcodeSymbology.dataMatrix:
        final mod = compute2dModuleSizeDots(
          symbology: BarcodeSymbology.dataMatrix,
          data: el.data,
          widthUm: el.widthUm,
          heightUm: el.heightUm,
          dpi: dpi,
          minDots: 2,
          maxDots: 30,
        );
        buf.writeln('^BX$rot,$mod,200,,,,_^FD${_escapeZplData(el.data)}^FS');
      case BarcodeSymbology.pdf417:
        buf.writeln('^B7$rot,$modW,2,0,0,N^FD${_escapeZplData(el.data)}^FS');
      case BarcodeSymbology.code39:
        buf.writeln('^B3$rot,N,$h,$hri,N^FD${_escapeZplData(el.data)}^FS');
      case BarcodeSymbology.itf:
        buf.writeln('^B2$rot,$h,$hri,N,N^FD${_escapeZplData(el.data)}^FS');
    }

    if (customHri) {
      final hriText = el.symbology == BarcodeSymbology.ean13
          ? el.data.replaceAll(RegExp(r'\D'), '')
          : el.data;
      _emitText(
        buf,
        ResolvedText(
          id: '${el.id}_hri',
          xUm: el.xUm,
          yUm: el.yUm + barHeightUm + hriGapUm,
          widthUm: el.widthUm,
          heightUm: hriHeightUm,
          rotation: el.rotation,
          text: hriText,
          fontFamily: 'DejaVuSans',
          fontSizePt: hriPt,
          bold: el.humanReadableBold,
          italic: false,
          alignment: el.humanReadableAlignment,
          wordWrap: true,
          maxLines: 1,
          invertColors: false,
        ),
        printer,
        mode,
        options,
        warnings,
      );
    }
  }

  void _emitShape(StringBuffer buf, ResolvedShape el, int dpi) {
    final x = DotConverter.umToDots(el.xUm, dpi);
    final y = DotConverter.umToDots(el.yUm, dpi);
    final w = math.max(1, DotConverter.umToDots(el.widthUm, dpi));
    final h = math.max(1, DotConverter.umToDots(el.heightUm, dpi));
    final stroke = math.max(1, DotConverter.umToDots(el.strokeWidthUm, dpi));

    if (!el.isOrthogonalRotation) {
      final bounds = computeRotatedBounds(
        widthDots: w,
        heightDots: h,
        rotationDegrees: el.rotationDegrees,
        minDimension: 4,
      );
      final bitmap = rasterizeShape(
        shape: el,
        dpi: dpi,
        polarity: MonochromeBitPolarity.oneIsBlack,
      );
      _emitGfa(
        buf,
        math.max(0, x + bounds.offsetXDots),
        math.max(0, y + bounds.offsetYDots),
        bitmap,
      );
      return;
    }

    switch (el.shapeKind) {
      case ShapeKind.rectangle:
        final t = el.filled ? math.min(w, h) : stroke;
        final rounding = (DotConverter.umToDots(el.cornerRadiusUm, dpi) ~/ 4)
            .clamp(0, 8);
        buf.writeln('^FO$x,$y^GB$w,$h,$t,B,$rounding^FS');
      case ShapeKind.line:
        final lineH = h <= stroke ? stroke : h;
        final lineW = w <= stroke ? stroke : w;
        final t = math.min(lineW, lineH);
        buf.writeln('^FO$x,$y^GB$lineW,$lineH,$t,B,0^FS');
      case ShapeKind.ellipse:
        final t = el.filled ? math.min(w, h) : stroke;
        buf.writeln('^FO$x,$y^GE$w,$h,$t,B^FS');
    }
  }

  void _emitImage(
    StringBuffer buf,
    ResolvedImage el,
    int dpi,
    CompileOptions options,
    List<String> warnings,
  ) {
    final x = DotConverter.umToDots(el.xUm, dpi);
    final y = DotConverter.umToDots(el.yUm, dpi);
    final preRaster = options.preRasterizedElements[el.id];
    if (preRaster != null) {
      _emitGfa(buf, x, y, preRaster);
      return;
    }
    if (el.base64Data.isEmpty) return;
    final rasterizer = options.imageRasterizer;
    if (rasterizer == null) {
      warnings.add('Image "${el.id}" skipped: no ImageRasterizer provided.');
      return;
    }
    final bytes = base64Decode(el.base64Data);
    final targetW = math.max(8, DotConverter.umToDots(el.widthUm, dpi));
    final targetH = math.max(8, DotConverter.umToDots(el.heightUm, dpi));
    final bitmap = rasterizer.rasterizeImage(
      imageBytes: bytes,
      targetWidthDots: targetW,
      targetHeightDots: targetH,
      ditheringMode: el.ditheringMode,
      threshold: el.threshold,
      polarity: MonochromeBitPolarity.oneIsBlack,
      rotationDegrees: el.rotationDegrees,
    );
    final shiftX = ((targetW - bitmap.widthDots) / 2.0).round();
    final shiftY = ((targetH - bitmap.heightDots) / 2.0).round();
    _emitGfa(buf, math.max(0, x + shiftX), math.max(0, y + shiftY), bitmap);
  }

  void _emitTable(
    StringBuffer buf,
    ResolvedTable el,
    PrinterProfile printer,
    TextRenderMode mode,
    CompileOptions options,
    List<String> warnings,
  ) {
    if (el.rows <= 0 || el.columns <= 0) return;
    final dpi = printer.dpi;
    final stroke = math.max(1, DotConverter.umToDots(el.borderWidthUm, dpi));
    final x0 = DotConverter.umToDots(el.xUm, dpi);
    final y0 = DotConverter.umToDots(el.yUm, dpi);
    final w = math.max(1, DotConverter.umToDots(el.widthUm, dpi));
    final h = math.max(1, DotConverter.umToDots(el.heightUm, dpi));

    // Outer frame
    buf.writeln('^FO$x0,$y0^GB$w,$h,$stroke,B,0^FS');

    final cellWUm = el.widthUm ~/ el.columns;
    final cellHUm = el.heightUm ~/ el.rows;

    // Horizontal inner dividers
    for (var r = 1; r < el.rows; r++) {
      final yLine = DotConverter.umToDots(el.yUm + r * cellHUm, dpi);
      buf.writeln('^FO$x0,$yLine^GB$w,$stroke,$stroke,B,0^FS');
    }
    // Vertical inner dividers
    for (var c = 1; c < el.columns; c++) {
      final xLine = DotConverter.umToDots(el.xUm + c * cellWUm, dpi);
      buf.writeln('^FO$xLine,$y0^GB$stroke,$h,$stroke,B,0^FS');
    }

    // Cell text
    for (var r = 0; r < el.rows && r < el.cellData.length; r++) {
      for (var c = 0; c < el.columns && c < el.cellData[r].length; c++) {
        final cellText = el.cellData[r][c];
        if (cellText.isEmpty) continue;
        final padUm = math.max(500, el.borderWidthUm * 2);
        _emitText(
          buf,
          ResolvedText(
            id: '${el.id}_r${r}_c$c',
            xUm: el.xUm + c * cellWUm + padUm,
            yUm: el.yUm + r * cellHUm + padUm,
            widthUm: math.max(1000, cellWUm - padUm * 2),
            heightUm: math.max(1000, cellHUm - padUm * 2),
            rotation: LabelRotation.deg0,
            text: cellText,
            fontFamily: el.fontFamily,
            fontSizePt: el.fontSizePt,
            bold: false,
            italic: false,
            alignment: TextAlignment.left,
            wordWrap: true,
            maxLines: 2,
            invertColors: false,
          ),
          printer,
          mode,
          options,
          warnings,
        );
      }
    }
  }

  void _emitGfa(StringBuffer buf, int x, int y, MonochromeBitmap bitmap) {
    final zplBitmap = bitmap.withPolarity(MonochromeBitPolarity.oneIsBlack);
    buf.writeln(
      '^FO$x,$y^GFA,${zplBitmap.totalBytes},${zplBitmap.totalBytes},'
      '${zplBitmap.bytesPerRow},${zplBitmap.toUpperHex()}^FS',
    );
  }

  String _zplOrientation(LabelRotation rotation) => switch (rotation) {
    LabelRotation.deg0 => 'N',
    LabelRotation.deg90 => 'R',
    LabelRotation.deg180 => 'I',
    LabelRotation.deg270 => 'B',
  };

  String _escapeZplData(String input) =>
      input.replaceAll('^', ' ').replaceAll('~', ' ');
}
