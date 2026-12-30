/// Novexx / Avery Dennison Easy Plug (Group H — ALX 924) native compiler.
///
/// Built verbatim against official manual `EasyPlug_04N_0616_En.pdf`:
/// - Bottom-left `(0, 0)` origin in millimeters (`#T<x>#J<y>`, PDF pp. 31, 120, 163)
/// - `#!A1`, `#N13` (UTF-8), `#IMS`/`#IMN`, `#ERN`, `#Q<n>/`, `#G` (PDF pp. 79, 106, 117, 125, 133)
/// - `#YN` scalable / Unicode TTF (`900..999` + `U` flag, PDF pp. 189–193)
/// - `#YB` 1D barcodes (`1`=EAN13, `13`=Code128, `15`=GS1-128 w/ `<FNC1>`, PDF pp. 174–177, 219)
/// - `#SQR` + `#FD` + `#VW` QR Code (PDF pp. 157–159), `#IDM` DataMatrix (PDF pp. 114–117)
/// - `#YL` line, `#YR` rectangle in mm (PDF pp. 188, 194)
/// - `#YIB<rows>/<bytesPerRow>/<rawBytes>` inline 1-bit bitmap (`1`=black, bottom-to-top, PDF p. 184)
/// - `#!X0` 40-char Group H status response parser (PDF pp. 87–88)
library;

import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:mta_core_contracts/mta_core_contracts.dart';
import 'package:mta_label_domain/mta_label_domain.dart';
import 'package:mta_label_raster/mta_label_raster.dart';

/// SOLID [PrinterCompiler] generating Novexx Easy Plug (Group H) commands.
class EasyPlugPrinterCompiler implements PrinterCompiler {
  const EasyPlugPrinterCompiler({this.printerAddress = 1});

  /// Easy Plug printer ID (`0..31`, default `1` -> `#!A1`).
  final int printerAddress;

  @override
  String get protocolId => KnownProtocols.easyplug;

  @override
  PrinterCapabilities get capabilities => const PrinterCapabilities(
    protocolId: KnownProtocols.easyplug,
    displayName: 'Novexx Easy Plug (ALX 924 Native)',
    fileExtension: 'ep',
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
    supportsNativeUtf8Turkish: true,
    supportsStatusQuery: true,
  );

  @override
  Future<CompiledPrintPayload> compile(
    ResolvedLabel rawLabel,
    PrinterProfile printer, {
    CompileOptions options = const CompileOptions(),
  }) async {
    final label = orientResolvedLabel(rawLabel);
    final mode = options.overrideTextRenderMode ?? printer.textRenderMode;
    final warnings = <String>[];
    final out = BytesBuilder(copy: false);

    // 1. Activate Easy Plug + UTF-8 (Group H, outside #ER..#Q — PDF pp. 79, 125)
    _writeUtf8(out, '#!A$printerAddress\r\n');
    _writeUtf8(out, '#N13\r\n');

    // 2. Material definition (#IMS for gap/blackMark, #IMN for continuous — PDF p. 117)
    final materialFlag = label.media.sensorType == MediaSensorType.continuous
        ? 'N'
        : 'S';
    final wMm = _fmtMm(label.media.widthUm);
    final hMm = _fmtMm(label.media.heightUm);
    _writeUtf8(out, '#IM$materialFlag$wMm/$hMm\r\n');

    // 3. Start format (#ERN — PDF p. 106)
    _writeUtf8(out, '#ERN\r\n');

    for (final el in label.elements) {
      switch (el) {
        case ResolvedText():
          _emitText(out, el, label.media, printer, mode, options, warnings);
        case ResolvedBarcode():
          _emitBarcode(out, el, label.media, printer, mode, options, warnings);
        case ResolvedShape():
          _emitShape(out, el, label.media, printer.dpi);
        case ResolvedImage():
          _emitImage(out, el, label.media, printer.dpi, options, warnings);
        case ResolvedTable():
          _emitTable(out, el, label.media, printer, mode, options, warnings);
      }
    }

    // 4. Quantity closes format (#Q<n>/ — PDF p. 133)
    final copies = label.copies < 1 ? 1 : label.copies;
    _writeUtf8(out, '#Q$copies/\r\n');

    return CompiledPrintPayload(
      protocolId: protocolId,
      bytes: out.takeBytes(),
      mimeType: capabilities.mimeType,
      fileExtension: capabilities.fileExtension,
      warnings: List<String>.unmodifiable(warnings),
    );
  }

  /// Group H immediate status acknowledgement `#!X0` (PDF pp. 87–88).
  @override
  Uint8List buildStatusQueryCommand() =>
      Uint8List.fromList(utf8.encode('#!X0'));

  /// Parses the Group H 40-char response `SaaaaAbcdMqqqqqqFeeeeeeKxxxxxxxxxxxxxxxx`.
  @override
  PrinterHealthState parseStatusResponse(Uint8List rawBytes) {
    if (rawBytes.isEmpty) return PrinterHealthState.unknown;
    final text = utf8.decode(rawBytes, allowMalformed: true).trim();
    final match = RegExp(r'^S(\d{4})A(\d)(\d)(\d)M(\d{6})').firstMatch(text);
    if (match == null) return PrinterHealthState.unknown;

    final statusCode = int.tryParse(match.group(1)!) ?? -1;
    final formatState = match.group(4); // 0=none, 1=open, 2=printing
    if (statusCode != 0) {
      // Common Novexx ALX status codes: 5001/5002 material/ribbon, 5008 head open
      if (statusCode == 5001) return PrinterHealthState.outOfPaper;
      if (statusCode == 5002) return PrinterHealthState.outOfRibbon;
      if (statusCode == 5008) return PrinterHealthState.headOpen;
      return PrinterHealthState.error;
    }
    if (formatState == '2') return PrinterHealthState.printing;
    return PrinterHealthState.ready;
  }

  void _emitText(
    BytesBuilder out,
    ResolvedText el,
    MediaSpec media,
    PrinterProfile printer,
    TextRenderMode mode,
    CompileOptions options,
    List<String> warnings,
  ) {
    final dpi = printer.dpi;
    final xMm = _fmtMm(el.xUm);
    final yBottomMm = _fmtBottomY(media.heightUm, el.yUm, el.heightUm);
    final wDots = math.max(8, DotConverter.umToDots(el.widthUm, dpi));
    final hDots = math.max(8, DotConverter.umToDots(el.heightUm, dpi));
    final fontDots = math.max(8, DotConverter.ptToDots(el.fontSizePt, dpi));

    final preRaster = options.preRasterizedElements[el.id];
    if (preRaster != null) {
      _emitYib(out, xMm, yBottomMm, preRaster);
      return;
    }

    final hasResidentUnicodeTtf =
        printer.residentUnicodeFontName != null &&
        printer.residentUnicodeFontName!.isNotEmpty;

    final needsTurkishFallback =
        mode == TextRenderMode.fullRaster ||
        (mode == TextRenderMode.smartHybrid &&
            ((containsNonAscii(el.text) && !hasResidentUnicodeTtf) ||
                (el.isOrthogonalRotation &&
                    el.rotation != LabelRotation.deg0)));

    if (needsTurkishFallback && options.textRasterizer != null) {
      final bounds = computeRotatedBounds(
        widthDots: wDots,
        heightDots: hDots,
        rotationDegrees: el.rotationDegrees,
        minDimension: 8,
      );
      final bitmap = options.textRasterizer!.rasterizeText(
        TextRasterRequest(
          text: el.text,
          widthDots: wDots,
          heightDots: hDots,
          fontSizeDots: fontDots.toDouble(),
          fontFamily: el.fontFamily,
          bold: el.bold,
          alignment: el.alignment,
          invertColors: el.invertColors,
          rotationDegrees: el.rotationDegrees,
          polarity: MonochromeBitPolarity.oneIsBlack,
        ),
      );
      if (el.rotationDegrees == 0.0) {
        _emitYib(out, xMm, yBottomMm, bitmap);
      } else {
        final shiftedXUm = math.max(
          0,
          el.xUm + DotConverter.dotsToUm(bounds.offsetXDots, dpi),
        );
        final shiftedYUm = math.max(
          0,
          el.yUm + DotConverter.dotsToUm(bounds.offsetYDots, dpi),
        );
        final shiftedHUm = DotConverter.dotsToUm(bitmap.heightDots, dpi);
        _emitYib(
          out,
          _fmtMm(shiftedXUm),
          _fmtBottomY(media.heightUm, shiftedYUm, shiftedHUm),
          bitmap,
        );
      }
      return;
    }

    // PDF p. 189: #YN supports orthogonal 0/1/2/3 AND free rotation D0..D359.
    final rotFlag = el.isOrthogonalRotation
        ? '${_easyPlugRotation(el.rotation)}'
        : 'D${el.rotationDegrees.round() % 360}';
    final align = switch (el.alignment) {
      TextAlignment.left => '',
      TextAlignment.center => 'M',
      TextAlignment.right => 'R',
    };
    final boldFlag = el.bold ? 'B' : '';
    final italicFlag = el.italic ? 'I' : '';
    final inverseFlag = el.invertColors ? 'E' : '';
    final escaped = _escapeEasyPlug(el.text);

    // PDF pp. 189–193: #YNz/flags/fontDots///TEXT#G
    // Internal scalable Speedo font 100 (ASCII); external Unicode TTF 900..999 with `U` flag.
    final fontId = hasResidentUnicodeTtf
        ? printer.residentUnicodeFontName!
        : '100';
    final unicodeFlag = hasResidentUnicodeTtf ? 'U' : '';
    final flags = '$rotFlag$inverseFlag$align$boldFlag$italicFlag$unicodeFlag';

    _writeUtf8(out, '#T$xMm#J$yBottomMm#YN$fontId/$flags/$fontDots///$escaped#G\r\n');
  }

  void _emitBarcode(
    BytesBuilder out,
    ResolvedBarcode el,
    MediaSpec media,
    PrinterProfile printer,
    TextRenderMode mode,
    CompileOptions options,
    List<String> warnings,
  ) {
    final xMm = _fmtMm(el.xUm);
    final rot = _easyPlugRotation(el.rotation);
    final modDots = el.moduleWidthDots.clamp(1, 30);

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
    final yBottomMm = _fmtBottomY(media.heightUm, el.yUm, barHeightUm);

    switch (el.symbology) {
      case BarcodeSymbology.qrCode:
        // PDF pp. 157–159: #FD/d/L#G + #SQR2/<ecc>A/<s>///#G + #T#J + #VW/L/"data"#G
        final ecc = el.qrErrorCorrection.code;
        final qrSize = compute2dModuleSizeDots(
          symbology: BarcodeSymbology.qrCode,
          data: el.data,
          widthUm: el.widthUm,
          heightUm: el.heightUm,
          dpi: printer.dpi,
          qrErrorCorrection: el.qrErrorCorrection,
          minDots: 2,
          maxDots: 30,
        );
        final escaped = _escapeEasyPlug(el.data).replaceAll('"', '""');
        _writeUtf8(out, '#FD/$rot/L#G\r\n');
        _writeUtf8(out, '#SQR2/${ecc}A/$qrSize///#G\r\n');
        _writeUtf8(out, '#T$xMm#J$yBottomMm\r\n');
        _writeUtf8(out, '#VW/L/"$escaped"#G\r\n');

      case BarcodeSymbology.dataMatrix:
        // PDF pp. 114–117: #IDM5/<rot>/<s>///<data>#G
        final dmSize = compute2dModuleSizeDots(
          symbology: BarcodeSymbology.dataMatrix,
          data: el.data,
          widthUm: el.widthUm,
          heightUm: el.heightUm,
          dpi: printer.dpi,
          minDots: 2,
          maxDots: 30,
        );
        final escaped = _escapeEasyPlug(el.data);
        _writeUtf8(out, '#T$xMm#J$yBottomMm#IDM5/$rot/$dmSize///$escaped#G\r\n');

      case BarcodeSymbology.gs1128:
        // PDF pp. 174–177, 219–220: #YB15/<rot><hri>B/<heightMm>/<modDots>///<data>#G
        // Leading <FNC1> is auto-generated by #YB15; variable-length AIs end with <FNC1>.
        final hMm = math.max(1, (barHeightUm / 1000).round());
        final hri = (el.showHumanReadable && !customHri) ? 'M' : 'O';
        final parsed = Gs1AiValidator.parse(el.data);
        final String payload;
        final String gs1ModeFlag;
        if (parsed.isValid) {
          payload = _formatEasyPlugGs1Parenthesized(parsed);
          gs1ModeFlag = 'B';
        } else {
          warnings.add('GS1-128 "${el.id}": ${parsed.errors.join('; ')}');
          payload = _escapeEasyPlug(el.data);
          gs1ModeFlag = 'X';
        }
        _writeUtf8(
          out,
          '#T$xMm#J$yBottomMm#YB15/$rot$hri$gs1ModeFlag/$hMm/$modDots///$payload#G\r\n',
        );

      case BarcodeSymbology.code128:
      case BarcodeSymbology.ean13:
      case BarcodeSymbology.code39:
      case BarcodeSymbology.itf:
      case BarcodeSymbology.pdf417:
        final z = switch (el.symbology) {
          BarcodeSymbology.ean13 => 1,
          BarcodeSymbology.code128 => 13,
          BarcodeSymbology.code39 => 7,
          BarcodeSymbology.itf => 12,
          BarcodeSymbology.pdf417 => 13, // fallback to Code128 if PDF417 requested
          _ => 13,
        };
        if (el.symbology == BarcodeSymbology.pdf417) {
          warnings.add(
            'Easy Plug native PDF417 not configured for "${el.id}"; emitted Code128.',
          );
        }
        final hMm = math.max(1, (barHeightUm / 1000).round());
        final hri = (el.showHumanReadable && !customHri) ? 'M' : 'O';
        final data = el.symbology == BarcodeSymbology.ean13
            ? el.data.replaceAll(RegExp(r'\D'), '')
            : _escapeEasyPlug(el.data);
        _writeUtf8(
          out,
          '#T$xMm#J$yBottomMm#YB$z/$rot$hri/$hMm/$modDots///$data#G\r\n',
        );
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
        media,
        printer,
        mode,
        options,
        warnings,
      );
    }
  }

  /// Formats GS1 AIs with `B` parenthesized mode + `<FNC1>` after variable AIs.
  String _formatEasyPlugGs1Parenthesized(Gs1ParseResult parsed) {
    final buf = StringBuffer();
    for (var i = 0; i < parsed.segments.length; i++) {
      final seg = parsed.segments[i];
      buf
        ..write('(${seg.ai})')
        ..write(_escapeEasyPlug(seg.value));
      final isLast = i == parsed.segments.length - 1;
      if (!seg.isFixedLength && !isLast) {
        buf.write('<FNC1>');
      }
    }
    return buf.toString();
  }

  void _emitShape(
    BytesBuilder out,
    ResolvedShape el,
    MediaSpec media,
    int dpi,
  ) {
    if (!el.isOrthogonalRotation) {
      final wDots = math.max(4, DotConverter.umToDots(el.widthUm, dpi));
      final hDots = math.max(4, DotConverter.umToDots(el.heightUm, dpi));
      final bounds = computeRotatedBounds(
        widthDots: wDots,
        heightDots: hDots,
        rotationDegrees: el.rotationDegrees,
        minDimension: 4,
      );
      final bitmap = rasterizeShape(
        shape: el,
        dpi: dpi,
        polarity: MonochromeBitPolarity.oneIsBlack,
      );
      final shiftedXUm = math.max(
        0,
        el.xUm + DotConverter.dotsToUm(bounds.offsetXDots, dpi),
      );
      final shiftedYUm = math.max(
        0,
        el.yUm + DotConverter.dotsToUm(bounds.offsetYDots, dpi),
      );
      final shiftedHUm = DotConverter.dotsToUm(bitmap.heightDots, dpi);
      _emitYib(
        out,
        _fmtMm(shiftedXUm),
        _fmtBottomY(media.heightUm, shiftedYUm, shiftedHUm),
        bitmap,
      );
      return;
    }

    final xMm = _fmtMm(el.xUm);
    final yBottomMm = _fmtBottomY(media.heightUm, el.yUm, el.heightUm);
    final rot = _easyPlugRotation(el.rotation);
    final strokeMm = _fmtMm(math.max(200, el.strokeWidthUm));
    final wMm = _fmtMm(math.max(1000, el.widthUm));
    final hMm = _fmtMm(math.max(1000, el.heightUm));

    switch (el.shapeKind) {
      case ShapeKind.line:
        // PDF p. 188: #YLa/d/h/l (thickness mm, length mm)
        final isVertical = el.heightUm > el.widthUm;
        final lengthMm = isVertical ? hMm : wMm;
        final lineRot = isVertical ? 1 : rot;
        _writeUtf8(out, '#T$xMm#J$yBottomMm#YL0/$lineRot/$strokeMm/$lengthMm#G\r\n');
      case ShapeKind.rectangle:
      case ShapeKind.ellipse:
        // PDF p. 194: #YRa/d/h/l/b (thickness mm, width mm, height mm)
        final thickMm = el.filled ? _fmtMm(math.min(el.widthUm, el.heightUm)) : strokeMm;
        _writeUtf8(out, '#T$xMm#J$yBottomMm#YR0/$rot/$thickMm/$wMm/$hMm#G\r\n');
    }
  }

  void _emitImage(
    BytesBuilder out,
    ResolvedImage el,
    MediaSpec media,
    int dpi,
    CompileOptions options,
    List<String> warnings,
  ) {
    final xMm = _fmtMm(el.xUm);
    final yBottomMm = _fmtBottomY(media.heightUm, el.yUm, el.heightUm);
    final preRaster = options.preRasterizedElements[el.id];
    if (preRaster != null) {
      _emitYib(out, xMm, yBottomMm, preRaster);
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
    if (el.rotationDegrees == 0.0) {
      _emitYib(out, xMm, yBottomMm, bitmap);
    } else {
      final shiftXUm = DotConverter.dotsToUm(
        ((targetW - bitmap.widthDots) / 2.0).round(),
        dpi,
      );
      final shiftYUm = DotConverter.dotsToUm(
        ((targetH - bitmap.heightDots) / 2.0).round(),
        dpi,
      );
      final shiftedXUm = math.max(0, el.xUm + shiftXUm);
      final shiftedYUm = math.max(0, el.yUm + shiftYUm);
      final shiftedHUm = DotConverter.dotsToUm(bitmap.heightDots, dpi);
      _emitYib(
        out,
        _fmtMm(shiftedXUm),
        _fmtBottomY(media.heightUm, shiftedYUm, shiftedHUm),
        bitmap,
      );
    }
  }

  void _emitTable(
    BytesBuilder out,
    ResolvedTable el,
    MediaSpec media,
    PrinterProfile printer,
    TextRenderMode mode,
    CompileOptions options,
    List<String> warnings,
  ) {
    if (el.rows <= 0 || el.columns <= 0) return;
    final xMm = _fmtMm(el.xUm);
    final yBottomMm = _fmtBottomY(media.heightUm, el.yUm, el.heightUm);
    final strokeMm = _fmtMm(math.max(200, el.borderWidthUm));
    final wMm = _fmtMm(el.widthUm);
    final hMm = _fmtMm(el.heightUm);

    // Outer frame
    _writeUtf8(out, '#T$xMm#J$yBottomMm#YR0/0/$strokeMm/$wMm/$hMm#G\r\n');

    final cellWUm = el.widthUm ~/ el.columns;
    final cellHUm = el.heightUm ~/ el.rows;

    for (var r = 1; r < el.rows; r++) {
      final lineYBottom = _fmtBottomY(media.heightUm, el.yUm + r * cellHUm, el.borderWidthUm);
      _writeUtf8(out, '#T$xMm#J$lineYBottom#YL0/0/$strokeMm/$wMm#G\r\n');
    }
    for (var c = 1; c < el.columns; c++) {
      final lineX = _fmtMm(el.xUm + c * cellWUm);
      _writeUtf8(out, '#T$lineX#J$yBottomMm#YL0/1/$strokeMm/$hMm#G\r\n');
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
          media,
          printer,
          mode,
          options,
          warnings,
        );
      }
    }
  }

  /// Emits `#YIB<rows>/<bytesPerRow>/<rawBytes>` (PDF p. 184):
  /// `1 = black`, `0 = white`, **bottom-to-top row order**.
  void _emitYib(
    BytesBuilder out,
    String xMm,
    String yBottomMm,
    MonochromeBitmap bitmap,
  ) {
    final normalized = flipRowsBottomToTop(
      bitmap.withPolarity(MonochromeBitPolarity.oneIsBlack),
    );
    _writeUtf8(
      out,
      '#T$xMm#J$yBottomMm#YIB${normalized.heightDots}/${normalized.bytesPerRow}/',
    );
    out.add(normalized.bytes);
    _writeUtf8(out, '\r\n');
  }

  int _easyPlugRotation(LabelRotation rotation) => switch (rotation) {
    LabelRotation.deg0 => 0,
    LabelRotation.deg90 => 1,
    LabelRotation.deg180 => 2,
    LabelRotation.deg270 => 3,
  };

  /// Escapes literal `#` as `##` per EasyPlug_04N_0616_En.pdf p. 23.
  String _escapeEasyPlug(String input) =>
      input.replaceAll('#', '##').replaceAll('\r', '').replaceAll('\n', ' ');

  String _fmtMm(int um) => DotConverter.umToMm(um).toStringAsFixed(2);

  /// Converts top-left `yUm` + `heightUm` into Easy Plug bottom-left `mm`.
  String _fmtBottomY(int labelHeightUm, int yUm, int heightUm) {
    final bottomUm = math.max(0, labelHeightUm - yUm - heightUm);
    return DotConverter.umToMm(bottomUm).toStringAsFixed(2);
  }

  void _writeUtf8(BytesBuilder out, String text) {
    out.add(utf8.encode(text));
  }
}
