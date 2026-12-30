/// Universal pure-Dart IR geometric orientation transform (`0° / 90° / 180° / 270°`).
///
/// Transforms a design-space [ResolvedLabel] into physical thermal roll space so
/// TSPL2, ZPL II, Easy Plug (Novexx ALX 924 Group H), and PDF all produce 100%
/// consistent rotated output without relying on printer-specific whole-label
/// rotation commands (which do not exist for 90°/270° in any thermal language).
library;

import 'dart:math' as math;

import '../model/label_element.dart';
import '../units/micrometer.dart';
import 'resolved_label.dart';

/// Computes the visual axis-aligned bounding box in micrometers of an
/// orthogonally rotated (`0° / 90° / 180° / 270°`) element centered at its
/// `(xUm + widthUm/2, yUm + heightUm/2)`.
({int leftUm, int topUm, int widthUm, int heightUm})
computeOrthogonalVisualBoxUm({
  required int xUm,
  required int yUm,
  required int widthUm,
  required int heightUm,
  required LabelRotation rotation,
}) {
  if (rotation == LabelRotation.deg0 || rotation == LabelRotation.deg180) {
    return (leftUm: xUm, topUm: yUm, widthUm: widthUm, heightUm: heightUm);
  }
  final cx = xUm + widthUm / 2.0;
  final cy = yUm + heightUm / 2.0;
  return (
    leftUm: (cx - heightUm / 2.0).round(),
    topUm: (cy - widthUm / 2.0).round(),
    widthUm: heightUm,
    heightUm: widthUm,
  );
}

/// Transforms [label] from upright design space into physical roll space
/// according to [overrideOrientation] (or `label.media.printOrientation`).
///
/// - `0°`: fast no-op.
/// - `90°` / `270°`: swaps physical media `widthUm <-> heightUm` and rotates
///   every element's center & angle clockwise.
/// - `180°`: preserves media dimensions and rotates every element 180°.
/// - Pre-decomposes [ResolvedTable] into shapes + cell texts and splits custom
///   1D barcode HRI into separate [ResolvedText] so rotated tables and HRI
///   render identically across all compilers.
ResolvedLabel orientResolvedLabel(
  ResolvedLabel label, {
  LabelRotation? overrideOrientation,
}) {
  final orient = overrideOrientation ?? label.media.printOrientation;
  if (orient == LabelRotation.deg0) {
    return label;
  }

  final designW = label.media.widthUm;
  final designH = label.media.heightUm;
  final deg = orient.degrees;

  final expanded = <ResolvedElement>[];
  for (final el in label.elements) {
    if (el is ResolvedTable) {
      expanded.addAll(_decomposeTable(el));
    } else if (el is ResolvedBarcode &&
        el.showHumanReadable &&
        !el.symbology.is2D &&
        el.hasCustomHumanReadableStyle) {
      expanded.addAll(_splitCustomHriBarcode(el));
    } else {
      expanded.add(el);
    }
  }

  final transformed = <ResolvedElement>[
    for (final el in expanded)
      _transformElement(el, designW: designW, designH: designH, orientDeg: deg),
  ];

  final physMedia = label.media.copyWith(
    widthUm: (deg == 90 || deg == 270) ? designH : designW,
    heightUm: (deg == 90 || deg == 270) ? designW : designH,
    printOrientation: LabelRotation.deg0,
  );

  return ResolvedLabel(
    media: physMedia,
    elements: transformed,
    copies: label.copies,
    templateName: label.templateName,
    variantSku: label.variantSku,
  );
}

({double cx, double cy}) _rotateCenter({
  required double cx,
  required double cy,
  required int designW,
  required int designH,
  required int orientDeg,
}) {
  return switch (orientDeg) {
    90 => (cx: designH - cy, cy: cx),
    180 => (cx: designW - cx, cy: designH - cy),
    270 => (cx: cy, cy: designW - cx),
    _ => (cx: cx, cy: cy),
  };
}

ResolvedElement _transformElement(
  ResolvedElement el, {
  required int designW,
  required int designH,
  required int orientDeg,
}) {
  final cx = el.xUm + el.widthUm / 2.0;
  final cy = el.yUm + el.heightUm / 2.0;
  final nextCenter = _rotateCenter(
    cx: cx,
    cy: cy,
    designW: designW,
    designH: designH,
    orientDeg: orientDeg,
  );

  final nextDeg = LabelRotation.normalizeDegrees(
    el.rotationDegrees + orientDeg,
  );
  final nextOrtho = LabelRotation.fromDegrees(nextDeg.round());

  switch (el) {
    case ResolvedText():
      return ResolvedText(
        id: el.id,
        xUm: (nextCenter.cx - el.widthUm / 2.0).round(),
        yUm: (nextCenter.cy - el.heightUm / 2.0).round(),
        widthUm: el.widthUm,
        heightUm: el.heightUm,
        rotation: nextOrtho,
        rotationDegrees: nextDeg,
        text: el.text,
        fontFamily: el.fontFamily,
        fontSizePt: el.fontSizePt,
        bold: el.bold,
        italic: el.italic,
        alignment: el.alignment,
        wordWrap: el.wordWrap,
        maxLines: el.maxLines,
        invertColors: el.invertColors,
      );

    case ResolvedBarcode():
      return ResolvedBarcode(
        id: el.id,
        xUm: (nextCenter.cx - el.widthUm / 2.0).round(),
        yUm: (nextCenter.cy - el.heightUm / 2.0).round(),
        widthUm: el.widthUm,
        heightUm: el.heightUm,
        rotation: nextOrtho,
        rotationDegrees: nextOrtho.degrees.toDouble(),
        symbology: el.symbology,
        data: el.data,
        showHumanReadable: el.showHumanReadable,
        humanReadableFontSizePt: el.humanReadableFontSizePt,
        humanReadableBold: el.humanReadableBold,
        humanReadableAlignment: el.humanReadableAlignment,
        moduleWidthDots: el.moduleWidthDots,
        qrErrorCorrection: el.qrErrorCorrection,
      );

    case ResolvedShape():
      if (el.isOrthogonalRotation) {
        final swap = orientDeg == 90 || orientDeg == 270;
        final nextW = swap ? el.heightUm : el.widthUm;
        final nextH = swap ? el.widthUm : el.heightUm;
        return ResolvedShape(
          id: el.id,
          xUm: (nextCenter.cx - nextW / 2.0).round(),
          yUm: (nextCenter.cy - nextH / 2.0).round(),
          widthUm: nextW,
          heightUm: nextH,
          rotation: LabelRotation.deg0,
          rotationDegrees: 0,
          shapeKind: el.shapeKind,
          strokeWidthUm: el.strokeWidthUm,
          filled: el.filled,
          cornerRadiusUm: el.cornerRadiusUm,
        );
      }
      return ResolvedShape(
        id: el.id,
        xUm: (nextCenter.cx - el.widthUm / 2.0).round(),
        yUm: (nextCenter.cy - el.heightUm / 2.0).round(),
        widthUm: el.widthUm,
        heightUm: el.heightUm,
        rotation: nextOrtho,
        rotationDegrees: nextDeg,
        shapeKind: el.shapeKind,
        strokeWidthUm: el.strokeWidthUm,
        filled: el.filled,
        cornerRadiusUm: el.cornerRadiusUm,
      );

    case ResolvedImage():
      return ResolvedImage(
        id: el.id,
        xUm: (nextCenter.cx - el.widthUm / 2.0).round(),
        yUm: (nextCenter.cy - el.heightUm / 2.0).round(),
        widthUm: el.widthUm,
        heightUm: el.heightUm,
        rotation: nextOrtho,
        rotationDegrees: nextDeg,
        assetId: el.assetId,
        base64Data: el.base64Data,
        ditheringMode: el.ditheringMode,
        threshold: el.threshold,
      );

    case ResolvedTable():
      // Tables are decomposed before reaching here; fallback preserves data.
      return el;
  }
}

List<ResolvedElement> _decomposeTable(ResolvedTable el) {
  final out = <ResolvedElement>[];
  final stroke = math.max(100, el.borderWidthUm);

  // Outer rectangle
  out.add(
    ResolvedShape(
      id: '${el.id}_border',
      xUm: el.xUm,
      yUm: el.yUm,
      widthUm: el.widthUm,
      heightUm: el.heightUm,
      rotation: el.rotation,
      rotationDegrees: el.rotationDegrees,
      shapeKind: ShapeKind.rectangle,
      strokeWidthUm: stroke,
      filled: false,
      cornerRadiusUm: 0,
    ),
  );

  final rows = math.max(1, el.rows);
  final cols = math.max(1, el.columns);
  final rowH = el.heightUm ~/ rows;
  final colW = el.widthUm ~/ cols;

  for (var r = 1; r < rows; r++) {
    out.add(
      ResolvedShape(
        id: '${el.id}_hr_$r',
        xUm: el.xUm,
        yUm: el.yUm + r * rowH,
        widthUm: el.widthUm,
        heightUm: stroke,
        rotation: LabelRotation.deg0,
        rotationDegrees: 0,
        shapeKind: ShapeKind.line,
        strokeWidthUm: stroke,
        filled: true,
        cornerRadiusUm: 0,
      ),
    );
  }
  for (var c = 1; c < cols; c++) {
    out.add(
      ResolvedShape(
        id: '${el.id}_vc_$c',
        xUm: el.xUm + c * colW,
        yUm: el.yUm,
        widthUm: stroke,
        heightUm: el.heightUm,
        rotation: LabelRotation.deg0,
        rotationDegrees: 0,
        shapeKind: ShapeKind.line,
        strokeWidthUm: stroke,
        filled: true,
        cornerRadiusUm: 0,
      ),
    );
  }

  const padUm = 800;
  for (var r = 0; r < rows && r < el.cellData.length; r++) {
    for (var c = 0; c < cols && c < el.cellData[r].length; c++) {
      final text = el.cellData[r][c];
      if (text.isEmpty) continue;
      out.add(
        ResolvedText(
          id: '${el.id}_c_${r}_$c',
          xUm: el.xUm + c * colW + padUm,
          yUm: el.yUm + r * rowH + padUm,
          widthUm: math.max(1000, colW - padUm * 2),
          heightUm: math.max(1000, rowH - padUm * 2),
          rotation: LabelRotation.deg0,
          rotationDegrees: 0,
          text: text,
          fontFamily: el.fontFamily,
          fontSizePt: el.fontSizePt,
          bold: r == 0,
          italic: false,
          alignment: TextAlignment.left,
          wordWrap: false,
          maxLines: 1,
          invertColors: false,
        ),
      );
    }
  }
  return out;
}

List<ResolvedElement> _splitCustomHriBarcode(ResolvedBarcode el) {
  final hriPt = el.humanReadableFontSizePt ?? 8.0;
  final hriHeightUm = math.max(2500, (DotConverter.ptToUm(hriPt) * 1.35).round());
  const hriGapUm = 400;
  final barHeightUm = math.max(4000, el.heightUm - hriHeightUm - hriGapUm);
  final hriText = el.symbology == BarcodeSymbology.ean13
      ? el.data.replaceAll(RegExp(r'\D'), '')
      : el.data;

  return [
    ResolvedBarcode(
      id: el.id,
      xUm: el.xUm,
      yUm: el.yUm,
      widthUm: el.widthUm,
      heightUm: barHeightUm,
      rotation: el.rotation,
      rotationDegrees: el.rotationDegrees,
      symbology: el.symbology,
      data: el.data,
      showHumanReadable: false,
      moduleWidthDots: el.moduleWidthDots,
      qrErrorCorrection: el.qrErrorCorrection,
    ),
    ResolvedText(
      id: '${el.id}_hri',
      xUm: el.xUm,
      yUm: el.yUm + barHeightUm + hriGapUm,
      widthUm: el.widthUm,
      heightUm: hriHeightUm,
      rotation: el.rotation,
      rotationDegrees: el.rotationDegrees,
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
  ];
}
