/// Turkish character detection and Windows-1254 (CP1254) byte encoding.
library;

import 'dart:typed_data';

/// Returns `true` if [text] contains any non-ASCII character (including
/// Turkish `Ç, Ğ, İ, Ö, Ş, Ü, ç, ğ, ı, ö, ş, ü`).
bool containsNonAscii(String text) {
  for (final unit in text.codeUnits) {
    if (unit > 0x7F) return true;
  }
  return false;
}

/// Exact Windows-1254 (Turkish) codepoint mapping for non-ASCII characters.
const Map<int, int> _cp1254Map = {
  0x20AC: 0x80, // €
  0x00A3: 0xA3, // £
  0x00A7: 0xA7, // §
  0x00B0: 0xB0, // °
  0x00B1: 0xB1, // ±
  0x00C7: 0xC7, // Ç
  0x011E: 0xD0, // Ğ
  0x00D6: 0xD6, // Ö
  0x015E: 0xDE, // Ş
  0x00DC: 0xDC, // Ü
  0x0130: 0xDD, // İ
  0x00DF: 0xDF, // ß
  0x00E7: 0xE7, // ç
  0x011F: 0xF0, // ğ
  0x00F6: 0xF6, // ö
  0x015F: 0xFE, // ş
  0x00FC: 0xFC, // ü
  0x0131: 0xFD, // ı
};

/// Encodes [text] into Windows-1254 single-byte sequence for TSPL `CODEPAGE 1254`.
/// Characters outside CP1254 are replaced with `?` (`0x3F`).
Uint8List encodeWindows1254(String text) {
  final out = Uint8List(text.runes.length);
  var index = 0;
  for (final rune in text.runes) {
    if (rune <= 0x7F) {
      out[index++] = rune;
    } else if (_cp1254Map.containsKey(rune)) {
      out[index++] = _cp1254Map[rune]!;
    } else if (rune <= 0xFF &&
        rune != 0xD0 &&
        rune != 0xDD &&
        rune != 0xDE &&
        rune != 0xF0 &&
        rune != 0xFD &&
        rune != 0xFE) {
      out[index++] = rune;
    } else {
      out[index++] = 0x3F; // '?'
    }
  }
  return out;
}
