/// Pure-Dart image decoder & 1-bit monochrome dithered rasterizer (`package:image`).
library;

import 'dart:typed_data';

import 'package:image/image.dart' as img;
import 'package:mta_core_contracts/mta_core_contracts.dart';
import 'package:mta_label_domain/mta_label_domain.dart';

import '../dithering/dithering.dart';

/// Pure-Dart [ImageRasterizer] decoding PNG/JPEG/BMP bytes, resizing to exact
/// printer dots, compositing over white, and packing into 1-bit monochrome.
class DartImageRasterizer implements ImageRasterizer {
  const DartImageRasterizer();

  @override
  MonochromeBitmap rasterizeImage({
    required Uint8List imageBytes,
    required int targetWidthDots,
    required int targetHeightDots,
    required ImageDitheringMode ditheringMode,
    required int threshold,
    required MonochromeBitPolarity polarity,
    double rotationDegrees = 0.0,
  }) {
    final decoded = img.decodeImage(imageBytes);
    if (decoded == null) {
      throw const FormatException('Unable to decode image bytes');
    }

    final width = targetWidthDots < 1 ? 1 : targetWidthDots;
    final height = targetHeightDots < 1 ? 1 : targetHeightDots;

    final resized = img.copyResize(
      decoded,
      width: width,
      height: height,
      interpolation: img.Interpolation.linear,
    );

    final deg = LabelRotation.normalizeDegrees(rotationDegrees);
    final img.Image prepared;
    if (deg == 0.0) {
      prepared = resized;
    } else {
      // Ensure alpha channel so empty rotated corners stay transparent and
      // composite cleanly onto opaque white thermal stock.
      final rgba = resized.numChannels == 4
          ? resized
          : resized.convert(numChannels: 4, alpha: 255);
      prepared = img.copyRotate(
        rgba,
        angle: deg,
        interpolation: img.Interpolation.linear,
      );
    }

    final outW = prepared.width;
    final outH = prepared.height;
    final luminance = List<double>.filled(outW * outH, 255.0);
    for (var y = 0; y < outH; y++) {
      for (var x = 0; x < outW; x++) {
        final px = prepared.getPixel(x, y);
        final alpha = prepared.numChannels >= 4 ? px.a / 255.0 : 1.0;
        // Composite over opaque white thermal label stock.
        final r = px.r * alpha + 255.0 * (1.0 - alpha);
        final g = px.g * alpha + 255.0 * (1.0 - alpha);
        final b = px.b * alpha + 255.0 * (1.0 - alpha);
        luminance[y * outW + x] = 0.299 * r + 0.587 * g + 0.114 * b;
      }
    }

    return packGrayscaleToMonochrome(
      luminance: luminance,
      width: outW,
      height: outH,
      ditheringMode: ditheringMode,
      threshold: threshold,
      polarity: polarity,
    );
  }
}
