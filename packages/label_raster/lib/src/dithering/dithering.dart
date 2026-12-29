/// 1-bit monochrome bitmap packing, thresholding, Floyd-Steinberg dithering,
/// and bottom-to-top row flipping (for Novexx Easy Plug `#YIB`).
library;

import 'dart:typed_data';
import 'package:mta_core_contracts/mta_core_contracts.dart';
import 'package:mta_label_domain/mta_label_domain.dart';

/// Packs a grayscale luminance buffer (`0` = black, `255` = white) of size
/// `[width] x [height]` into a 1-bit MSB-first [MonochromeBitmap].
MonochromeBitmap packGrayscaleToMonochrome({
  required List<double> luminance,
  required int width,
  required int height,
  required ImageDitheringMode ditheringMode,
  required int threshold,
  required MonochromeBitPolarity polarity,
}) {
  final safeWidth = width < 1 ? 1 : width;
  final safeHeight = height < 1 ? 1 : height;
  final bytesPerRow = (safeWidth + 7) >> 3;
  final packed = Uint8List(bytesPerRow * safeHeight);

  // Fill background bytes for white (0x00 if 1=black, 0xFF if 0=black).
  if (polarity == MonochromeBitPolarity.zeroIsBlack) {
    packed.fillRange(0, packed.length, 0xFF);
  }

  final work = Float64List.fromList(luminance);
  final clampedThreshold = threshold.clamp(0, 255).toDouble();

  for (var y = 0; y < safeHeight; y++) {
    final rowOffset = y * bytesPerRow;
    for (var x = 0; x < safeWidth; x++) {
      final idx = y * safeWidth + x;
      final oldVal = work[idx];
      final isBlack = oldVal < clampedThreshold;

      if (ditheringMode == ImageDitheringMode.floydSteinberg) {
        final newVal = isBlack ? 0.0 : 255.0;
        final err = oldVal - newVal;
        if (x + 1 < safeWidth) {
          work[idx + 1] += err * (7.0 / 16.0);
        }
        if (y + 1 < safeHeight) {
          final nextRow = (y + 1) * safeWidth;
          if (x - 1 >= 0) work[nextRow + x - 1] += err * (3.0 / 16.0);
          work[nextRow + x] += err * (5.0 / 16.0);
          if (x + 1 < safeWidth) work[nextRow + x + 1] += err * (1.0 / 16.0);
        }
      }

      if (isBlack) {
        final byteIdx = rowOffset + (x >> 3);
        final bitMask = 0x80 >> (x & 7);
        if (polarity == MonochromeBitPolarity.oneIsBlack) {
          packed[byteIdx] |= bitMask;
        } else {
          packed[byteIdx] &= ~bitMask;
        }
      }
    }
  }

  return MonochromeBitmap(
    widthDots: safeWidth,
    heightDots: safeHeight,
    bytesPerRow: bytesPerRow,
    bytes: packed,
    polarity: polarity,
  );
}

/// Reverses row order of [bitmap] from top-to-bottom into bottom-to-top.
///
/// Required by Novexx Easy Plug `#YIB` / `#YI` (EasyPlug_04N_0616_En.pdf p. 184).
MonochromeBitmap flipRowsBottomToTop(MonochromeBitmap bitmap) {
  final flipped = Uint8List(bitmap.bytes.length);
  final rowLen = bitmap.bytesPerRow;
  for (var y = 0; y < bitmap.heightDots; y++) {
    final srcRow = bitmap.heightDots - 1 - y;
    flipped.setRange(
      y * rowLen,
      (y + 1) * rowLen,
      bitmap.bytes,
      srcRow * rowLen,
    );
  }
  return MonochromeBitmap(
    widthDots: bitmap.widthDots,
    heightDots: bitmap.heightDots,
    bytesPerRow: bitmap.bytesPerRow,
    bytes: flipped,
    polarity: bitmap.polarity,
  );
}
