/// Pure-Dart 2D barcode (DataMatrix ECC 200 & QR Code) module-size calculator
/// ensuring thermal printer output matches the designed bounding box in mm.
library;

import 'dart:math' as math;

import '../model/label_element.dart';
import 'micrometer.dart';

/// Estimates the square ECC 200 DataMatrix grid dimension `N` (`N × N` modules)
/// needed to encode [data] (ISO/IEC 16022 square symbol table).
int estimateDataMatrixModules(String data) {
  final len = data.length;
  if (len <= 0) return 10;

  final digitsOnly = RegExp(r'^\d+$').hasMatch(data);
  // Effective ASCII codeword count (digit pairs pack 2 digits -> 1 codeword).
  final effectiveBytes = digitsOnly ? (len + 1) ~/ 2 : len;

  // ISO/IEC 16022 ECC 200 square symbol (modules, max ASCII/byte codewords).
  const table = <(int, int)>[
    (10, 3),
    (12, 5),
    (14, 8),
    (16, 12),
    (18, 18),
    (20, 22),
    (22, 30),
    (24, 36),
    (26, 44),
    (32, 62),
    (36, 86),
    (40, 114),
    (44, 144),
    (48, 174),
    (52, 204),
    (64, 280),
    (72, 368),
    (80, 456),
    (88, 576),
    (96, 696),
    (104, 816),
    (120, 1050),
    (132, 1304),
    (144, 1558),
  ];

  for (final (modules, capacity) in table) {
    if (effectiveBytes <= capacity) return modules;
  }
  return 144;
}

/// Estimates the QR Code grid dimension `N` (`21 + 4*(version-1)`) needed for
/// [data] at [ecc] using ISO/IEC 18004 byte-mode capacities.
int estimateQrModules(String data, QrErrorCorrection ecc) {
  final len = data.length;
  // Byte capacities for Versions 1..10 by ECC level (L, M, Q, H).
  final caps = switch (ecc) {
    QrErrorCorrection.low => const [17, 32, 53, 78, 106, 134, 154, 192, 230, 271],
    QrErrorCorrection.medium => const [14, 26, 42, 62, 84, 106, 122, 152, 180, 213],
    QrErrorCorrection.quartile => const [11, 20, 32, 46, 60, 74, 86, 108, 130, 151],
    QrErrorCorrection.high => const [7, 14, 24, 34, 44, 58, 64, 84, 98, 119],
  };
  for (var i = 0; i < caps.length; i++) {
    if (len <= caps[i]) {
      return 21 + i * 4;
    }
  }
  // Rough linear growth beyond V10 (each version adds ~20..30 bytes & 4 modules)
  final extraVersions = ((len - caps.last) / 24.0).ceil();
  final version = (10 + extraVersions).clamp(10, 40);
  return 21 + (version - 1) * 4;
}

/// Computes the exact integer dot size per module (`x#` / `^BX` / `^BQ` / `#IDM`
/// / `#SQR`) so a 2D barcode fills its designed `(widthUm × heightUm)` box at
/// [dpi] as closely as possible without overflowing.
int compute2dModuleSizeDots({
  required BarcodeSymbology symbology,
  required String data,
  required int widthUm,
  required int heightUm,
  required int dpi,
  QrErrorCorrection qrErrorCorrection = QrErrorCorrection.medium,
  int minDots = 2,
  int maxDots = 20,
}) {
  final boxDots = math.min(
    DotConverter.umToDots(widthUm, dpi),
    DotConverter.umToDots(heightUm, dpi),
  );
  if (boxDots <= 0) return minDots;

  final modules = switch (symbology) {
    BarcodeSymbology.dataMatrix => estimateDataMatrixModules(data),
    BarcodeSymbology.qrCode => estimateQrModules(data, qrErrorCorrection),
    _ => 21,
  };
  final raw = (boxDots / modules).floor();
  return raw.clamp(minDots, maxDots);
}
