import 'dart:io';
import 'dart:typed_data';

import 'package:image/image.dart' as img;
import 'package:mta_core_contracts/mta_core_contracts.dart';
import 'package:mta_label_domain/mta_label_domain.dart';
import 'package:mta_label_raster/mta_label_raster.dart';
import 'package:test/test.dart';

void main() {
  group('Turkish charset & CP1254', () {
    test('detects Turkish characters and encodes Windows-1254 accurately', () {
      expect(containsNonAscii('Hello 123'), isFalse);
      expect(containsNonAscii('Çiğ Köfte 500g'), isTrue);

      final encoded = encodeWindows1254('ÇĞIİÖŞÜçğıiöşü');
      expect(
        encoded,
        equals(
          Uint8List.fromList([
            0xC7, // Ç
            0xD0, // Ğ
            0x49, // I
            0xDD, // İ
            0xD6, // Ö
            0xDE, // Ş
            0xDC, // Ü
            0xE7, // ç
            0xF0, // ğ
            0xFD, // ı
            0x69, // i
            0xF6, // ö
            0xFE, // ş
            0xFC, // ü
          ]),
        ),
      );
    });
  });

  group('Monochrome packing & bottom-to-top flip', () {
    test('packs ZPL (1=black) and TSPL (0=black) opposite polarities', () {
      // 8x2: row 0 = 4 black + 4 white (0xF0 for 1=black), row 1 = all white (0x00)
      final lum = [
        0.0, 0.0, 0.0, 0.0, 255.0, 255.0, 255.0, 255.0,
        255.0, 255.0, 255.0, 255.0, 255.0, 255.0, 255.0, 255.0,
      ];

      final zplBmp = packGrayscaleToMonochrome(
        luminance: lum,
        width: 8,
        height: 2,
        ditheringMode: ImageDitheringMode.threshold,
        threshold: 128,
        polarity: MonochromeBitPolarity.oneIsBlack,
      );
      expect(zplBmp.bytes, equals([0xF0, 0x00]));

      final tsplBmp = packGrayscaleToMonochrome(
        luminance: lum,
        width: 8,
        height: 2,
        ditheringMode: ImageDitheringMode.threshold,
        threshold: 128,
        polarity: MonochromeBitPolarity.zeroIsBlack,
      );
      expect(tsplBmp.bytes, equals([0x0F, 0xFF]));

      final easyPlugFlipped = flipRowsBottomToTop(zplBmp);
      expect(easyPlugFlipped.bytes, equals([0x00, 0xF0]));
    });
  });

  group('LibGfxTextRasterizer baseline regression', () {
    test('renders single-line Turkish text visibly inside top rows (not clipped)', () {
      final fontFile = File(r'C:\Windows\Fonts\arial.ttf');
      if (!fontFile.existsSync()) return;

      final rasterizer = LibGfxTextRasterizer(
        defaultFontBytes: fontFile.readAsBytesSync(),
      );
      final bmp = rasterizer.rasterizeText(
        const TextRasterRequest(
          text: 'Çiğ Köfte 500g',
          widthDots: 320,
          heightDots: 48,
          fontSizeDots: 24,
          polarity: MonochromeBitPolarity.oneIsBlack,
        ),
      );

      final blackBits = bmp.bytes.fold<int>(0, (sum, b) {
        var n = b;
        var c = 0;
        while (n > 0) {
          c += n & 1;
          n >>= 1;
        }
        return sum + c;
      });
      // Must render visible glyphs (not an empty clipped bitmap!)
      expect(blackBits, greaterThan(150));

      // Verify Y-up multi-line order: Line 0 ("MMMM") has far more ink than
      // Line 1 ("."), so the top half of the bitmap must have more black pixels
      // than the bottom half!
      final multi = rasterizer.rasterizeText(
        const TextRasterRequest(
          text: 'MMMMMM\n.',
          widthDots: 240,
          heightDots: 96,
          fontSizeDots: 28,
          polarity: MonochromeBitPolarity.oneIsBlack,
        ),
      );
      int countRange(int startRow, int endRow) {
        var total = 0;
        for (var r = startRow; r < endRow; r++) {
          for (var c = 0; c < multi.bytesPerRow; c++) {
            var b = multi.bytes[r * multi.bytesPerRow + c];
            while (b > 0) {
              total += b & 1;
              b >>= 1;
            }
          }
        }
        return total;
      }

      final topHalfInk = countRange(0, 48);
      final bottomHalfInk = countRange(48, 96);
      expect(topHalfInk, greaterThan(bottomHalfInk * 3));
    });
  });

  group('Free rotation rasterization (text, shape, image)', () {
    int countBlackOneIsBlack(MonochromeBitmap bmp) {
      var total = 0;
      for (var b in bmp.bytes) {
        while (b > 0) {
          total += b & 1;
          b >>= 1;
        }
      }
      return total;
    }

    test('LibGfxTextRasterizer expands AABB and renders visible 45 deg text', () {
      final fontFile = File(r'C:\Windows\Fonts\arial.ttf');
      if (!fontFile.existsSync()) return;

      final rasterizer = LibGfxTextRasterizer(
        defaultFontBytes: fontFile.readAsBytesSync(),
      );
      final expectedBounds = computeRotatedBounds(
        widthDots: 200,
        heightDots: 48,
        rotationDegrees: 45,
        minDimension: 8,
      );
      final bmp = rasterizer.rasterizeText(
        const TextRasterRequest(
          text: 'Çiğ Köfte',
          widthDots: 200,
          heightDots: 48,
          fontSizeDots: 24,
          rotationDegrees: 45,
          polarity: MonochromeBitPolarity.oneIsBlack,
        ),
      );

      expect(bmp.widthDots, equals(expectedBounds.widthDots));
      expect(bmp.heightDots, equals(expectedBounds.heightDots));
      expect(countBlackOneIsBlack(bmp), greaterThan(100));
      // Top-left corner (0, 0) outside rotated box must stay white (0).
      expect(bmp.bytes.first & 0x80, equals(0));
    });

    test('rasterizeShape renders 45 deg hollow rectangle with white corners', () {
      const shape = ResolvedShape(
        id: 's1',
        xUm: 10000,
        yUm: 10000,
        widthUm: 20000,
        heightUm: 10000,
        rotation: LabelRotation.deg0,
        rotationDegrees: 45,
        shapeKind: ShapeKind.rectangle,
        strokeWidthUm: 600,
        filled: false,
        cornerRadiusUm: 0,
      );
      final bmp = rasterizeShape(
        shape: shape,
        dpi: 203,
        polarity: MonochromeBitPolarity.oneIsBlack,
      );
      expect(bmp.widthDots, greaterThan(160));
      expect(bmp.heightDots, greaterThan(160));
      expect(countBlackOneIsBlack(bmp), greaterThan(500));
      expect(bmp.bytes.first & 0x80, equals(0));
    });

    test('DartImageRasterizer rotates 45 deg with white corners', () {
      final src = img.Image(width: 24, height: 24);
      img.fill(src, color: img.ColorRgb8(0, 0, 0));
      final png = Uint8List.fromList(img.encodePng(src));

      final bmp = const DartImageRasterizer().rasterizeImage(
        imageBytes: png,
        targetWidthDots: 24,
        targetHeightDots: 24,
        ditheringMode: ImageDitheringMode.threshold,
        threshold: 128,
        polarity: MonochromeBitPolarity.oneIsBlack,
        rotationDegrees: 45,
      );
      expect(bmp.widthDots, greaterThan(24));
      expect(bmp.heightDots, greaterThan(24));
      expect(countBlackOneIsBlack(bmp), greaterThan(300));
      expect(bmp.bytes.first & 0x80, equals(0));
    });

    test('single-line tight box auto-fits instead of clipping 2nd word and renders bold TTF', () {
      final regFile = File(r'C:\Windows\Fonts\arial.ttf');
      final boldFile = File(r'C:\Windows\Fonts\arialbd.ttf');
      if (!regFile.existsSync()) return;

      final rasterizer = LibGfxTextRasterizer(
        defaultFontBytes: regFile.readAsBytesSync(),
        defaultBoldFontBytes:
            boldFile.existsSync() ? boldFile.readAsBytesSync() : null,
      );

      // Exact regression from physical 80x80mm Pallet Label: 62x6mm = 496x48 dots at 16pt (45 dots)
      final boldBmp = rasterizer.rasterizeText(
        const TextRasterRequest(
          text: 'ACIDIC HEMODIALYSIS',
          widthDots: 496,
          heightDots: 48,
          fontSizeDots: 45,
          bold: true,
          rotationDegrees: 270,
          polarity: MonochromeBitPolarity.oneIsBlack,
        ),
      );
      final regBmp = rasterizer.rasterizeText(
        const TextRasterRequest(
          text: 'ACIDIC HEMODIALYSIS',
          widthDots: 496,
          heightDots: 48,
          fontSizeDots: 45,
          bold: false,
          rotationDegrees: 270,
          polarity: MonochromeBitPolarity.oneIsBlack,
        ),
      );

      // At 270°, width (496) runs vertically along heightDots (496).
      // Both top half (HEMODIALYSIS) and bottom half (ACIDIC) MUST have dark pixels!
      expect(boldBmp.heightDots, equals(496));
      final stride = boldBmp.bytesPerRow;
      var topHalfInk = 0;
      var bottomHalfInk = 0;
      for (var y = 0; y < boldBmp.heightDots; y++) {
        for (var b = 0; b < stride; b++) {
          var v = boldBmp.bytes[y * stride + b];
          var c = 0;
          while (v > 0) {
            c += v & 1;
            v >>= 1;
          }
          if (y < boldBmp.heightDots ~/ 2) {
            topHalfInk += c;
          } else {
            bottomHalfInk += c;
          }
        }
      }
      expect(topHalfInk, greaterThan(300));
      expect(bottomHalfInk, greaterThan(300));
      expect(topHalfInk + bottomHalfInk, greaterThan(countBlackOneIsBlack(regBmp)));
    });
  });
}
