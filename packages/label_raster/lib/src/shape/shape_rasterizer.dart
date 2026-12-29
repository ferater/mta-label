/// Pure-Dart vector shape rasterizer for arbitrarily rotated rectangles,
/// lines, and ellipses on thermal printers (TSPL / ZPL / Easy Plug).
library;

import 'dart:math' as math;

import 'package:libgfx/libgfx.dart' as gfx;
import 'package:mta_core_contracts/mta_core_contracts.dart';
import 'package:mta_label_domain/mta_label_domain.dart';

import '../dithering/dithering.dart';

/// Rasterizes a [ResolvedShape] at any angle `0°–359°` into a crisp 1-bit
/// [MonochromeBitmap] whose dimensions match [computeRotatedBounds].
MonochromeBitmap rasterizeShape({
  required ResolvedShape shape,
  required int dpi,
  required MonochromeBitPolarity polarity,
}) {
  final width = DotConverter.umToDots(shape.widthUm, dpi).clamp(4, 16384);
  final height = DotConverter.umToDots(shape.heightUm, dpi).clamp(4, 16384);
  final strokePx =
      DotConverter.umToDots(shape.strokeWidthUm, dpi).clamp(1, 200).toDouble();
  final deg = LabelRotation.normalizeDegrees(shape.rotationDegrees);
  final bounds = computeRotatedBounds(
    widthDots: width,
    heightDots: height,
    rotationDegrees: deg,
    minDimension: 4,
  );

  final engine = gfx.GraphicsEngine(bounds.widthDots, bounds.heightDots);
  final white = gfx.Color.fromRGBA(255, 255, 255, 255);
  final black = gfx.Color.fromRGBA(0, 0, 0, 255);
  engine.canvas.clear(white);

  if (deg != 0.0) {
    engine.translate(bounds.widthDots / 2.0, bounds.heightDots / 2.0);
    engine.rotate(-deg * math.pi / 180.0);
    engine.translate(-width / 2.0, -height / 2.0);
  }

  engine.fillStyle = black;
  engine.strokeStyle = black;
  engine.lineWidth = strokePx;

  final w = width.toDouble();
  final h = height.toDouble();
  final halfStroke = strokePx / 2.0;

  switch (shape.shapeKind) {
    case ShapeKind.rectangle:
      final inset = shape.filled ? 0.0 : halfStroke;
      final rw = math.max(1.0, w - inset * 2);
      final rh = math.max(1.0, h - inset * 2);
      final radiusDots =
          DotConverter.umToDots(shape.cornerRadiusUm, dpi).toDouble();
      final path = radiusDots > 0.5
          ? gfx.PathBuilder().roundRect(inset, inset, rw, rh, radiusDots).build()
          : gfx.PathBuilder().rect(inset, inset, rw, rh).build();
      if (shape.filled) {
        engine.fill(path);
      } else {
        engine.stroke(path);
      }
    case ShapeKind.line:
      final path = gfx.PathBuilder().rect(0, 0, w, h).build();
      engine.fill(path);
    case ShapeKind.ellipse:
      final rx = math.max(1.0, w / 2.0 - (shape.filled ? 0.0 : halfStroke));
      final ry = math.max(1.0, h / 2.0 - (shape.filled ? 0.0 : halfStroke));
      final path = gfx.PathBuilder()
          .ellipse(w / 2.0, h / 2.0, rx, ry, 0, 0, 2 * math.pi, false)
          .build();
      if (shape.filled) {
        engine.fill(path);
      } else {
        engine.stroke(path);
      }
  }

  final outW = bounds.widthDots;
  final outH = bounds.heightDots;
  final luminance = List<double>.filled(outW * outH, 255.0);
  for (var y = 0; y < outH; y++) {
    for (var x = 0; x < outW; x++) {
      final px = engine.canvas.pixel(x, y);
      luminance[y * outW + x] =
          0.299 * px.red + 0.587 * px.green + 0.114 * px.blue;
    }
  }

  return packGrayscaleToMonochrome(
    luminance: luminance,
    width: outW,
    height: outH,
    ditheringMode: ImageDitheringMode.threshold,
    threshold: 160,
    polarity: polarity,
  );
}
