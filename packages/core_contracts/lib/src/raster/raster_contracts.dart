/// Monochrome 1-bit raster bitmap representation and [TextRasterizer] port.
library;

import 'dart:math' as math;
import 'dart:typed_data';
import 'package:mta_label_domain/mta_label_domain.dart';

/// Axis-aligned bounding box for a rectangle rotated around its center.
class RotatedBounds {
  const RotatedBounds({
    required this.widthDots,
    required this.heightDots,
    required this.offsetXDots,
    required this.offsetYDots,
  });

  /// Expanded width of the rotated AABB in printer dots.
  final int widthDots;

  /// Expanded height of the rotated AABB in printer dots.
  final int heightDots;

  /// Horizontal shift from the unrotated top-left corner to the AABB top-left
  /// (typically <= 0 when the AABB grows around the element center).
  final int offsetXDots;

  /// Vertical shift from the unrotated top-left corner to the AABB top-left.
  final int offsetYDots;
}

/// Computes the exact center-preserving AABB for a [widthDots] × [heightDots]
/// element rotated clockwise by [rotationDegrees].
RotatedBounds computeRotatedBounds({
  required int widthDots,
  required int heightDots,
  required double rotationDegrees,
  int minDimension = 1,
}) {
  final w = widthDots < minDimension ? minDimension : widthDots;
  final h = heightDots < minDimension ? minDimension : heightDots;
  final deg = LabelRotation.normalizeDegrees(rotationDegrees);
  if (deg == 0.0) {
    return RotatedBounds(
      widthDots: w,
      heightDots: h,
      offsetXDots: 0,
      offsetYDots: 0,
    );
  }
  final rad = deg * math.pi / 180.0;
  final cosA = math.cos(rad).abs();
  final sinA = math.sin(rad).abs();
  final aabbW = (w * cosA + h * sinA).ceil().clamp(minDimension, 16384);
  final aabbH = (w * sinA + h * cosA).ceil().clamp(minDimension, 16384);
  return RotatedBounds(
    widthDots: aabbW,
    heightDots: aabbH,
    offsetXDots: ((w - aabbW) / 2.0).round(),
    offsetYDots: ((h - aabbH) / 2.0).round(),
  );
}

/// Bit polarity convention for packed 1-bit monochrome bitmaps.
enum MonochromeBitPolarity {
  /// `1` bit = printed black dot, `0` = white (ZPL `^GFA`).
  oneIsBlack,

  /// `0` bit = printed black dot, `1` = white (TSPL `BITMAP`).
  zeroIsBlack,
}

/// Immutable packed 1-bit monochrome bitmap (MSB-first, row-major top-to-bottom).
class MonochromeBitmap {
  const MonochromeBitmap({
    required this.widthDots,
    required this.heightDots,
    required this.bytesPerRow,
    required this.bytes,
    required this.polarity,
  });

  final int widthDots;
  final int heightDots;
  final int bytesPerRow;
  final Uint8List bytes;
  final MonochromeBitPolarity polarity;

  int get totalBytes => bytes.length;

  /// Returns a new [MonochromeBitmap] converted to [targetPolarity] if needed.
  MonochromeBitmap withPolarity(MonochromeBitPolarity targetPolarity) {
    if (polarity == targetPolarity) return this;
    final inverted = Uint8List(bytes.length);
    for (var i = 0; i < bytes.length; i++) {
      inverted[i] = (~bytes[i]) & 0xFF;
    }
    return MonochromeBitmap(
      widthDots: widthDots,
      heightDots: heightDots,
      bytesPerRow: bytesPerRow,
      bytes: inverted,
      polarity: targetPolarity,
    );
  }

  /// Formats packed bytes as uppercase ASCII hexadecimal (for ZPL `^GFA`).
  String toUpperHex() {
    final buffer = StringBuffer();
    for (final byte in bytes) {
      buffer.write(byte.toRadixString(16).padLeft(2, '0').toUpperCase());
    }
    return buffer.toString();
  }
}

/// Parameters for rasterizing a text element to a 1-bit monochrome bitmap.
class TextRasterRequest {
  const TextRasterRequest({
    required this.text,
    required this.widthDots,
    required this.heightDots,
    required this.fontSizeDots,
    this.fontFamily = 'DejaVuSans',
    this.bold = false,
    this.alignment = TextAlignment.left,
    this.invertColors = false,
    this.rotationDegrees = 0.0,
    this.polarity = MonochromeBitPolarity.oneIsBlack,
  });

  final String text;
  final int widthDots;
  final int heightDots;
  final double fontSizeDots;
  final String fontFamily;
  final bool bold;
  final TextAlignment alignment;
  final bool invertColors;
  final double rotationDegrees;
  final MonochromeBitPolarity polarity;
}

/// Port for rasterizing Unicode/Turkish TTF text into 1-bit thermal bitmaps.
abstract interface class TextRasterizer {
  MonochromeBitmap rasterizeText(TextRasterRequest request);
}

/// Port for converting encoded PNG/JPEG bytes to 1-bit monochrome bitmaps.
abstract interface class ImageRasterizer {
  MonochromeBitmap rasterizeImage({
    required Uint8List imageBytes,
    required int targetWidthDots,
    required int targetHeightDots,
    required ImageDitheringMode ditheringMode,
    required int threshold,
    required MonochromeBitPolarity polarity,
    double rotationDegrees = 0.0,
  });
}
