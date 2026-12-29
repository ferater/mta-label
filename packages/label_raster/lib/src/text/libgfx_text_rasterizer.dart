/// Pure-Dart TTF Unicode/Turkish text rasterizer backed by `libgfx` (BSD-3-Clause).
library;

import 'dart:math' as math;
import 'dart:typed_data';

import 'package:libgfx/libgfx.dart' as gfx;
import 'package:mta_core_contracts/mta_core_contracts.dart';
import 'package:mta_label_domain/mta_label_domain.dart';

import '../dithering/dithering.dart';

/// Pure-Dart [TextRasterizer] rendering TTF Unicode text (including Turkish
/// `Ç, Ğ, İ, Ö, Ş, Ü, ç, ğ, ı, ö, ş, ü`) into crisp 1-bit monochrome bitmaps.
///
/// Works identically in pure-Dart CLI servers (`dart build cli` / Docker) and
/// Flutter clients with zero native C/FFI dependencies.
class LibGfxTextRasterizer implements TextRasterizer {
  LibGfxTextRasterizer({
    Map<String, Uint8List> fontFamilies = const {},
    Uint8List? defaultFontBytes,
  }) : _fonts = Map<String, Uint8List>.from(fontFamilies),
       _defaultFontBytes =
           defaultFontBytes ??
           (fontFamilies.isNotEmpty ? fontFamilies.values.first : null);

  final Map<String, Uint8List> _fonts;
  final Uint8List? _defaultFontBytes;

  /// Registers a TTF font byte buffer under [familyName] at runtime.
  void registerFont(String familyName, Uint8List ttfBytes) {
    _fonts[familyName] = ttfBytes;
  }

  bool get hasLoadedFonts => _defaultFontBytes != null || _fonts.isNotEmpty;

  @override
  MonochromeBitmap rasterizeText(TextRasterRequest request) {
    final width = request.widthDots < 8 ? 8 : request.widthDots;
    final height = request.heightDots < 8 ? 8 : request.heightDots;
    final deg = LabelRotation.normalizeDegrees(request.rotationDegrees);
    final bounds = computeRotatedBounds(
      widthDots: width,
      heightDots: height,
      rotationDegrees: deg,
      minDimension: 8,
    );
    final canvasW = bounds.widthDots;
    final canvasH = bounds.heightDots;
    final fontBytes = _fonts[request.fontFamily] ?? _defaultFontBytes;

    if (fontBytes == null) {
      return _rasterizeFallbackBlock(request, canvasW, canvasH);
    }

    final engine = gfx.GraphicsEngine(canvasW, canvasH);
    final black = gfx.Color.fromRGBA(0, 0, 0, 255);
    final white = gfx.Color.fromRGBA(255, 255, 255, 255);
    final fgColor = request.invertColors ? white : black;

    // Outside the rotated text box must always remain clean white paper.
    engine.canvas.clear(deg == 0.0 && request.invertColors ? black : white);
    final fontResult = engine.readFont(fontBytes);
    if (fontResult case gfx.Err()) {
      return _rasterizeFallbackBlock(request, canvasW, canvasH);
    }

    if (deg != 0.0) {
      // libgfx uses Y-up user space; clockwise screen rotation = -rad.
      engine.translate(canvasW / 2.0, canvasH / 2.0);
      engine.rotate(-deg * math.pi / 180.0);
      engine.translate(-width / 2.0, -height / 2.0);
      if (request.invertColors) {
        engine.fillStyle = black;
        engine.fillRect(0, 0, width.toDouble(), height.toDouble());
      }
    }

    engine.fontSize = request.fontSizeDots.clamp(8.0, 400.0);
    engine.fillStyle = fgColor;
    // libgfx uses Y-up user space (y = height is top edge, y = 0 is bottom edge)
    // and maps to top-down Bitmap pixels automatically. Place Line 0 at
    // `height - ascentPx` and step downward (`- i * lineHeight`).
    engine.textBaseline = gfx.TextBaseline.alphabetic;
    engine.textAlign = switch (request.alignment) {
      TextAlignment.left => gfx.TextAlign.left,
      TextAlignment.center => gfx.TextAlign.center,
      TextAlignment.right => gfx.TextAlign.right,
    };

    final drawX = switch (request.alignment) {
      TextAlignment.left => 0.0,
      TextAlignment.center => width / 2.0,
      TextAlignment.right => width.toDouble(),
    };

    final lines = _wrapLines(request.text, width.toDouble(), engine);
    final sampleMetrics = engine.measureText('İĞÜŞÖÇAg');
    final ascentPx = sampleMetrics.ascent.abs() > 0
        ? sampleMetrics.ascent.abs()
        : engine.fontSize * 0.85;
    final descentPx = sampleMetrics.descent.abs() > 0
        ? sampleMetrics.descent.abs()
        : engine.fontSize * 0.22;
    final lineHeight = engine.fontSize * 1.18;
    for (var i = 0; i < lines.length; i++) {
      final baselineY = height - ascentPx - i * lineHeight;
      if (baselineY + ascentPx < 0) break;
      if (baselineY - descentPx > height) continue;
      engine.fillText(lines[i], drawX, baselineY);
    }

    final luminance = List<double>.filled(canvasW * canvasH, 255.0);
    for (var y = 0; y < canvasH; y++) {
      for (var x = 0; x < canvasW; x++) {
        final px = engine.canvas.pixel(x, y);
        luminance[y * canvasW + x] =
            0.299 * px.red + 0.587 * px.green + 0.114 * px.blue;
      }
    }

    return packGrayscaleToMonochrome(
      luminance: luminance,
      width: canvasW,
      height: canvasH,
      ditheringMode: ImageDitheringMode.threshold,
      threshold: 160,
      polarity: request.polarity,
    );
  }

  List<String> _wrapLines(
    String text,
    double maxWidth,
    gfx.GraphicsEngine engine,
  ) {
    final result = <String>[];
    for (final paragraph in text.split('\n')) {
      final words = paragraph.split(' ');
      final current = StringBuffer();
      for (final word in words) {
        final candidate = current.isEmpty ? word : '${current.toString()} $word';
        final metrics = engine.measureText(candidate);
        if (metrics.width <= maxWidth || current.isEmpty) {
          current
            ..clear()
            ..write(candidate);
        } else {
          result.add(current.toString());
          current
            ..clear()
            ..write(word);
        }
      }
      result.add(current.toString());
    }
    return result;
  }

  /// Minimal deterministic fallback bitmap when no TTF font bytes have been
  /// registered yet (e.g., unit tests without font assets).
  MonochromeBitmap _rasterizeFallbackBlock(
    TextRasterRequest request,
    int width,
    int height,
  ) {
    final luminance = List<double>.filled(
      width * height,
      request.invertColors ? 0.0 : 255.0,
    );
    final fg = request.invertColors ? 255.0 : 0.0;
    final charStep = (request.fontSizeDots * 0.6).round().clamp(4, 24);
    final barHeight = (request.fontSizeDots * 0.7).round().clamp(4, height - 2);
    var cursorX = 2;
    for (final rune in request.text.runes) {
      if (cursorX + charStep >= width) break;
      if (rune != 0x20) {
        for (var y = 2; y < barHeight && y < height; y++) {
          for (var dx = 0; dx < charStep - 1 && cursorX + dx < width; dx++) {
            final isBorder =
                y == 2 ||
                y == barHeight - 1 ||
                dx == 0 ||
                dx == charStep - 2;
            if (isBorder) {
              luminance[y * width + cursorX + dx] = fg;
            }
          }
        }
      }
      cursorX += charStep;
    }

    return packGrayscaleToMonochrome(
      luminance: luminance,
      width: width,
      height: height,
      ditheringMode: ImageDitheringMode.threshold,
      threshold: 128,
      polarity: request.polarity,
    );
  }
}
