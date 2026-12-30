/// TSPL / TSPL2 printer language compiler (Gainscha GA-2408T native).
library;

import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:mta_core_contracts/mta_core_contracts.dart';
import 'package:mta_label_domain/mta_label_domain.dart';
import 'package:mta_label_raster/mta_label_raster.dart';

/// SOLID [PrinterCompiler] generating TSPL2 commands with exact binary `BITMAP`
/// (`0 = black`, `1 = white`) and Gainscha GA-2408T `<ESC>!?` status parsing.
class TsplPrinterCompiler implements PrinterCompiler {
  const TsplPrinterCompiler();

  @override
  String get protocolId => KnownProtocols.tspl;

  @override
  PrinterCapabilities get capabilities => const PrinterCapabilities(
    protocolId: KnownProtocols.tspl,
    displayName: 'TSPL / TSPL2 (Gainscha GA-2408T Native)',
    fileExtension: 'tspl',
    mimeType: 'application/octet-stream',
    nativeSymbologies: {
      BarcodeSymbology.code128,
      BarcodeSymbology.gs1128,
      BarcodeSymbology.ean13,
      BarcodeSymbology.qrCode,
      BarcodeSymbology.dataMatrix,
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
    final mode = options.overrideTextRenderMode ?? printer.textRenderMode;
    final warnings = <String>[];
    final out = BytesBuilder(copy: false);

    final wMm = _fmtMm(label.media.widthUm);
    final hMm = _fmtMm(label.media.heightUm);
    final gapMm = _fmtMm(label.media.gapUm);
    final gapOffMm = _fmtMm(label.media.gapOffsetUm);

    _writeAscii(out, 'SIZE $wMm mm, $hMm mm\r\n');
    switch (label.media.sensorType) {
      case MediaSensorType.gap:
        _writeAscii(out, 'GAP $gapMm mm, $gapOffMm mm\r\n');
      case MediaSensorType.blackMark:
        _writeAscii(out, 'BLINE $gapMm mm, $gapOffMm mm\r\n');
      case MediaSensorType.continuous:
        _writeAscii(out, 'GAP 0 mm, 0 mm\r\n');
    }
    _writeAscii(out, 'DIRECTION 1,0\r\n');
    _writeAscii(out, 'REFERENCE 0,0\r\n');

    final useUtf8 =
        printer.residentUnicodeFontName != null &&
        printer.residentUnicodeFontName!.isNotEmpty;
    _writeAscii(out, useUtf8 ? 'CODEPAGE UTF-8\r\n' : 'CODEPAGE 1254\r\n');
    _writeAscii(out, 'CLS\r\n');

    for (final el in label.elements) {
      switch (el) {
        case ResolvedText():
          _emitText(out, el, printer, mode, options, warnings, useUtf8);
        case ResolvedBarcode():
          _emitBarcode(out, el, printer, mode, options, warnings, useUtf8);
        case ResolvedShape():
          _emitShape(out, el, dpi);
        case ResolvedImage():
          _emitImage(out, el, dpi, options, warnings);
        case ResolvedTable():
          _emitTable(out, el, printer, mode, options, warnings, useUtf8);
      }
    }

    final copies = label.copies < 1 ? 1 : label.copies;
    _writeAscii(out, 'PRINT 1,$copies\r\n');

    return CompiledPrintPayload(
      protocolId: protocolId,
      bytes: out.takeBytes(),
      mimeType: capabilities.mimeType,
      fileExtension: capabilities.fileExtension,
      warnings: List<String>.unmodifiable(warnings),
    );
  }

  ({int x, int y}) _tsplAnchorDots({
    required int xUm,
    required int yUm,
    required int widthUm,
    required int heightUm,
    required LabelRotation rotation,
    required int dpi,
  }) {
    final vis = computeOrthogonalVisualBoxUm(
      xUm: xUm,
      yUm: yUm,
      widthUm: widthUm,
      heightUm: heightUm,
      rotation: rotation,
    );
    return switch (rotation) {
      LabelRotation.deg0 => (
        x: math.max(0, DotConverter.umToDots(vis.leftUm, dpi)),
        y: math.max(0, DotConverter.umToDots(vis.topUm, dpi)),
      ),
      LabelRotation.deg90 => (
        x: math.max(0, DotConverter.umToDots(vis.leftUm + vis.widthUm, dpi)),
        y: math.max(0, DotConverter.umToDots(vis.topUm, dpi)),
      ),
      LabelRotation.deg180 => (
        x: math.max(0, DotConverter.umToDots(vis.leftUm + vis.widthUm, dpi)),
        y: math.max(0, DotConverter.umToDots(vis.topUm + vis.heightUm, dpi)),
      ),
      LabelRotation.deg270 => (
        x: math.max(0, DotConverter.umToDots(vis.leftUm, dpi)),
        y: math.max(0, DotConverter.umToDots(vis.topUm + vis.heightUm, dpi)),
      ),
    };
  }

  /// Immediate TSPL status query (`<ESC>!?` / `0x1B 0x21 0x3F`).
  @override
  Uint8List buildStatusQueryCommand() =>
      Uint8List.fromList(const [0x1B, 0x21, 0x3F]);

  /// Decodes the Gainscha / TSPL single-byte bitmask returned by `<ESC>!?`.
  @override
  PrinterHealthState parseStatusResponse(Uint8List rawBytes) {
    if (rawBytes.isEmpty) return PrinterHealthState.unknown;
    final status = rawBytes.first;
    if (status == 0x00) return PrinterHealthState.ready;
    if ((status & 0x01) != 0) return PrinterHealthState.headOpen;
    if ((status & 0x02) != 0) return PrinterHealthState.paperJam;
    if ((status & 0x04) != 0) return PrinterHealthState.outOfPaper;
    if ((status & 0x08) != 0) return PrinterHealthState.outOfRibbon;
    if ((status & 0x20) != 0) return PrinterHealthState.printing;
    if ((status & 0x80) != 0) return PrinterHealthState.error;
    return PrinterHealthState.unknown;
  }

  void _emitText(
    BytesBuilder out,
    ResolvedText el,
    PrinterProfile printer,
    TextRenderMode mode,
    CompileOptions options,
    List<String> warnings,
    bool useUtf8,
  ) {
    final dpi = printer.dpi;
    final x = DotConverter.umToDots(el.xUm, dpi);
    final y = DotConverter.umToDots(el.yUm, dpi);
    final w = math.max(8, DotConverter.umToDots(el.widthUm, dpi));
    final h = math.max(8, DotConverter.umToDots(el.heightUm, dpi));
    final fontDots = math.max(8, DotConverter.ptToDots(el.fontSizePt, dpi));

    final preRaster = options.preRasterizedElements[el.id];
    if (preRaster != null) {
      _emitBitmap(out, x, y, preRaster);
      return;
    }

    final needsRaster =
        !el.isOrthogonalRotation ||
        mode == TextRenderMode.fullRaster ||
        (mode == TextRenderMode.smartHybrid &&
            ((containsNonAscii(el.text) && !useUtf8) ||
                el.rotation != LabelRotation.deg0 ||
                el.alignment != TextAlignment.left ||
                el.bold ||
                el.invertColors));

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
          polarity: MonochromeBitPolarity.zeroIsBlack,
        ),
      );
      _emitBitmap(
        out,
        math.max(0, x + bounds.offsetXDots),
        math.max(0, y + bounds.offsetYDots),
        bitmap,
      );
      return;
    }

    if (needsRaster && options.textRasterizer == null) {
      warnings.add(
        'TSPL text "${el.id}" requires rasterization (Turkish/non-ASCII or '
        'free rotation ${el.rotationDegrees.toStringAsFixed(0)}°) without '
        'TextRasterizer; falling back to orthogonal TEXT.',
      );
    }

    final fontName = useUtf8 ? printer.residentUnicodeFontName! : '0';
    // TSPL2 scalable font "0" and downloaded TTF fonts take point size (pt)
    // for x_multiplication / y_multiplication (NOT pixel dots).
    final scale = el.fontSizePt.round().clamp(6, 200);
    final escaped = el.text.replaceAll('"', r'\["]').replaceAll('\r', '').replaceAll('\n', ' ');

    final anchor = _tsplAnchorDots(
      xUm: el.xUm,
      yUm: el.yUm,
      widthUm: el.widthUm,
      heightUm: el.heightUm,
      rotation: el.rotation,
      dpi: dpi,
    );
    _writeAscii(
      out,
      'TEXT ${anchor.x},${anchor.y},"$fontName",${el.rotation.degrees},$scale,$scale,"',
    );
    if (useUtf8) {
      out.add(utf8.encode(escaped));
    } else {
      out.add(encodeWindows1254(escaped));
    }
    _writeAscii(out, '"\r\n');
  }

  void _emitBarcode(
    BytesBuilder out,
    ResolvedBarcode el,
    PrinterProfile printer,
    TextRenderMode mode,
    CompileOptions options,
    List<String> warnings,
    bool useUtf8,
  ) {
    final dpi = printer.dpi;
    final w = math.max(16, DotConverter.umToDots(el.widthUm, dpi));
    final rot = el.rotation.degrees;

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
    final anchor = _tsplAnchorDots(
      xUm: el.xUm,
      yUm: el.yUm,
      widthUm: el.widthUm,
      heightUm: barHeightUm,
      rotation: el.rotation,
      dpi: dpi,
    );
    final x = anchor.x;
    final y = anchor.y;

    final readable = (!el.showHumanReadable || customHri)
        ? 0
        : switch (el.humanReadableAlignment) {
            TextAlignment.left => 1,
            TextAlignment.center => 2,
            TextAlignment.right => 3,
          };
    final narrow = el.moduleWidthDots.clamp(1, 10);
    final wide = narrow * 2;
    final safeData = el.data.replaceAll('"', '');

    switch (el.symbology) {
      case BarcodeSymbology.code128:
        _writeAscii(
          out,
          'BARCODE $x,$y,"128",$h,$readable,$rot,$narrow,$wide,"$safeData"\r\n',
        );
      case BarcodeSymbology.gs1128:
        final parsed = Gs1AiValidator.parse(el.data);
        final payload = parsed.isValid
            ? parsed.encodeWithFnc1(fnc1Token: '!102', leadingFnc1: true)
            : '!102$safeData';
        if (!parsed.isValid) {
          warnings.add('GS1-128 "${el.id}": ${parsed.errors.join('; ')}');
        }
        _writeAscii(
          out,
          'BARCODE $x,$y,"128M",$h,$readable,$rot,$narrow,$wide,"$payload"\r\n',
        );
      case BarcodeSymbology.ean13:
        final digits = el.data.replaceAll(RegExp(r'\D'), '');
        _writeAscii(
          out,
          'BARCODE $x,$y,"EAN13",$h,$readable,$rot,$narrow,$wide,"$digits"\r\n',
        );
      case BarcodeSymbology.code39:
        _writeAscii(
          out,
          'BARCODE $x,$y,"39",$h,$readable,$rot,$narrow,$wide,"$safeData"\r\n',
        );
      case BarcodeSymbology.itf:
        _writeAscii(
          out,
          'BARCODE $x,$y,"25",$h,$readable,$rot,$narrow,$wide,"$safeData"\r\n',
        );
      case BarcodeSymbology.qrCode:
        final ecc = el.qrErrorCorrection.code;
        final cellW = compute2dModuleSizeDots(
          symbology: BarcodeSymbology.qrCode,
          data: safeData,
          widthUm: el.widthUm,
          heightUm: el.heightUm,
          dpi: dpi,
          qrErrorCorrection: el.qrErrorCorrection,
          minDots: 2,
          maxDots: 10,
        );
        _writeAscii(
          out,
          'QRCODE $x,$y,$ecc,$cellW,A,$rot,M2,S7,"$safeData"\r\n',
        );
      case BarcodeSymbology.dataMatrix:
        final mod = compute2dModuleSizeDots(
          symbology: BarcodeSymbology.dataMatrix,
          data: safeData,
          widthUm: el.widthUm,
          heightUm: el.heightUm,
          dpi: dpi,
          minDots: 2,
          maxDots: 20,
        );
        final estModules = estimateDataMatrixModules(safeData);
        final dmW = math.max(w, estModules * mod + mod * 2);
        final dmH = math.max(h, estModules * mod + mod * 2);
        final vis = computeOrthogonalVisualBoxUm(
          xUm: el.xUm,
          yUm: el.yUm,
          widthUm: el.widthUm,
          heightUm: el.heightUm,
          rotation: el.rotation,
        );
        final dmX = math.max(0, DotConverter.umToDots(vis.leftUm, dpi));
        final dmY = math.max(0, DotConverter.umToDots(vis.topUm, dpi));
        final rotParam = rot != 0 ? ',r$rot' : '';
        _writeAscii(
          out,
          'DMATRIX $dmX,$dmY,$dmW,$dmH,x$mod$rotParam,"$safeData"\r\n',
        );
      case BarcodeSymbology.pdf417:
        _writeAscii(out, 'PDF417 $x,$y,$w,$h,$rot,"$safeData"\r\n');
    }

    if (customHri) {
      final hriText = el.symbology == BarcodeSymbology.ean13
          ? el.data.replaceAll(RegExp(r'\D'), '')
          : el.data;
      _emitText(
        out,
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
          wordWrap: false,
          maxLines: 1,
          invertColors: false,
        ),
        printer,
        mode,
        options,
        warnings,
        useUtf8,
      );
    }
  }

  void _emitShape(BytesBuilder out, ResolvedShape el, int dpi) {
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
        polarity: MonochromeBitPolarity.zeroIsBlack,
      );
      _emitBitmap(
        out,
        math.max(0, x + bounds.offsetXDots),
        math.max(0, y + bounds.offsetYDots),
        bitmap,
      );
      return;
    }

    switch (el.shapeKind) {
      case ShapeKind.rectangle:
        if (el.filled) {
          _writeAscii(out, 'BAR $x,$y,$w,$h\r\n');
        } else {
          // TSPL BOX takes end coordinates (x_end, y_end), NOT width/height!
          _writeAscii(out, 'BOX $x,$y,${x + w},${y + h},$stroke\r\n');
        }
      case ShapeKind.line:
        final lineH = h <= stroke ? stroke : h;
        final lineW = w <= stroke ? stroke : w;
        _writeAscii(out, 'BAR $x,$y,$lineW,$lineH\r\n');
      case ShapeKind.ellipse:
        _writeAscii(out, 'ELLIPSE $x,$y,$w,$h,$stroke\r\n');
    }
  }

  void _emitImage(
    BytesBuilder out,
    ResolvedImage el,
    int dpi,
    CompileOptions options,
    List<String> warnings,
  ) {
    final x = DotConverter.umToDots(el.xUm, dpi);
    final y = DotConverter.umToDots(el.yUm, dpi);
    final preRaster = options.preRasterizedElements[el.id];
    if (preRaster != null) {
      _emitBitmap(out, x, y, preRaster);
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
      polarity: MonochromeBitPolarity.zeroIsBlack,
      rotationDegrees: el.rotationDegrees,
    );
    final shiftX = ((targetW - bitmap.widthDots) / 2.0).round();
    final shiftY = ((targetH - bitmap.heightDots) / 2.0).round();
    _emitBitmap(out, math.max(0, x + shiftX), math.max(0, y + shiftY), bitmap);
  }

  void _emitTable(
    BytesBuilder out,
    ResolvedTable el,
    PrinterProfile printer,
    TextRenderMode mode,
    CompileOptions options,
    List<String> warnings,
    bool useUtf8,
  ) {
    if (el.rows <= 0 || el.columns <= 0) return;
    final dpi = printer.dpi;
    final stroke = math.max(1, DotConverter.umToDots(el.borderWidthUm, dpi));
    final x0 = DotConverter.umToDots(el.xUm, dpi);
    final y0 = DotConverter.umToDots(el.yUm, dpi);
    final w = math.max(1, DotConverter.umToDots(el.widthUm, dpi));
    final h = math.max(1, DotConverter.umToDots(el.heightUm, dpi));

    _writeAscii(out, 'BOX $x0,$y0,${x0 + w},${y0 + h},$stroke\r\n');

    final cellWUm = el.widthUm ~/ el.columns;
    final cellHUm = el.heightUm ~/ el.rows;

    for (var r = 1; r < el.rows; r++) {
      final yLine = DotConverter.umToDots(el.yUm + r * cellHUm, dpi);
      _writeAscii(out, 'BAR $x0,$yLine,$w,$stroke\r\n');
    }
    for (var c = 1; c < el.columns; c++) {
      final xLine = DotConverter.umToDots(el.xUm + c * cellWUm, dpi);
      _writeAscii(out, 'BAR $xLine,$y0,$stroke,$h\r\n');
    }

    for (var r = 0; r < el.rows && r < el.cellData.length; r++) {
      for (var c = 0; c < el.columns && c < el.cellData[r].length; c++) {
        final cellText = el.cellData[r][c];
        if (cellText.isEmpty) continue;
        final padUm = math.max(500, el.borderWidthUm * 2);
        _emitText(
          out,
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
          useUtf8,
        );
      }
    }
  }

  /// Emits TSPL `BITMAP` command with verified polarity `0 = black, 1 = white`.
  void _emitBitmap(BytesBuilder out, int x, int y, MonochromeBitmap bitmap) {
    final tsplBitmap = bitmap.withPolarity(MonochromeBitPolarity.zeroIsBlack);
    _writeAscii(
      out,
      'BITMAP $x,$y,${tsplBitmap.bytesPerRow},${tsplBitmap.heightDots},0,',
    );
    out.add(tsplBitmap.bytes);
    _writeAscii(out, '\r\n');
  }

  void _writeAscii(BytesBuilder out, String text) {
    out.add(utf8.encode(text));
  }

  String _fmtMm(int um) {
    final mm = DotConverter.umToMm(um);
    return mm == mm.roundToDouble()
        ? mm.toInt().toString()
        : mm.toStringAsFixed(2);
  }
}
