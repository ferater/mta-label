/// GS1-128 / GS1 DataMatrix Application Identifier parser, validator & FNC1 encoder.
library;

/// Single parsed GS1 Application Identifier segment.
class Gs1Segment {
  const Gs1Segment({
    required this.ai,
    required this.value,
    required this.isFixedLength,
  });

  final String ai;
  final String value;
  final bool isFixedLength;
}

/// Result of parsing a parenthesized GS1 payload such as `(01)08690000000012(10)LOT42`.
class Gs1ParseResult {
  const Gs1ParseResult({
    required this.segments,
    required this.errors,
  });

  final List<Gs1Segment> segments;
  final List<String> errors;

  bool get isValid => errors.isEmpty && segments.isNotEmpty;

  /// Formats the GS1 payload for any target printer compiler using the given
  /// [fnc1Token] (e.g. `>8` for ZPL `^BC`, `!102` for TSPL `128M`, `\u001D` for raw GS).
  String encodeWithFnc1({
    required String fnc1Token,
    bool leadingFnc1 = true,
  }) {
    final buffer = StringBuffer();
    if (leadingFnc1) buffer.write(fnc1Token);
    for (var i = 0; i < segments.length; i++) {
      final seg = segments[i];
      buffer
        ..write(seg.ai)
        ..write(seg.value);
      final isLast = i == segments.length - 1;
      if (!seg.isFixedLength && !isLast) {
        buffer.write(fnc1Token);
      }
    }
    return buffer.toString();
  }

  /// Human-readable parenthesized GS1 string, e.g. `(01)...(10)...`.
  String toHumanReadable() =>
      segments.map((s) => '(${s.ai})${s.value}').join();
}

/// Pure-Dart GS1 AI specification table and parser.
abstract final class Gs1AiValidator {
  /// Standard GS1 predefined fixed-length AIs (no trailing FNC1 needed).
  static const Map<String, int> _fixedLengths = {
    '00': 18, // SSCC
    '01': 14, // GTIN
    '02': 14, // Content GTIN
    '11': 6, // Production date YYMMDD
    '12': 6, // Due date
    '13': 6, // Packaging date
    '15': 6, // Best before date
    '16': 6, // Sell by date
    '17': 6, // Expiration date
    '20': 2, // Internal variant
    '41': 13, // GLN (410..417 are 3-digit AIs, handled below)
  };

  static bool _isFixedLengthAi(String ai) {
    if (_fixedLengths.containsKey(ai)) return true;
    // 31xx..36xx trade measures (4-digit AI, 6-digit value)
    if (ai.length == 4) {
      final prefix = int.tryParse(ai.substring(0, 2));
      if (prefix != null && prefix >= 31 && prefix <= 36) return true;
    }
    // 410..417 GLN (3-digit AI, 13-digit value)
    if (ai.length == 3 && ai.startsWith('41')) return true;
    return false;
  }

  static int? _expectedFixedLength(String ai) {
    if (_fixedLengths.containsKey(ai)) return _fixedLengths[ai];
    if (ai.length == 4) {
      final prefix = int.tryParse(ai.substring(0, 2));
      if (prefix != null && prefix >= 31 && prefix <= 36) return 6;
    }
    if (ai.length == 3 && ai.startsWith('41')) return 13;
    return null;
  }

  /// Parses a parenthesized GS1 string `(AI)value(AI)value...`.
  static Gs1ParseResult parse(String input) {
    final trimmed = input.trim();
    if (trimmed.isEmpty) {
      return const Gs1ParseResult(
        segments: [],
        errors: ['GS1 payload cannot be empty'],
      );
    }

    final regex = RegExp(r'\((\d{2,4})\)([^\(]+)');
    final matches = regex.allMatches(trimmed).toList(growable: false);
    if (matches.isEmpty) {
      return const Gs1ParseResult(
        segments: [],
        errors: [
          'GS1 payload must use parenthesized Application Identifiers, '
          'e.g. (01)08690000000012(10)LOT1',
        ],
      );
    }

    final segments = <Gs1Segment>[];
    final errors = <String>[];
    var consumed = 0;

    for (final m in matches) {
      if (m.start != consumed) {
        errors.add('Unexpected characters before (${m.group(1)})');
      }
      consumed = m.end;
      final ai = m.group(1)!;
      final value = m.group(2)!;
      final isFixed = _isFixedLengthAi(ai);
      final expectedLen = _expectedFixedLength(ai);

      if (expectedLen != null && value.length != expectedLen) {
        errors.add(
          'AI ($ai) requires exactly $expectedLen digits, got ${value.length}',
        );
      }
      if (isFixed && !RegExp(r'^\d+$').hasMatch(value)) {
        errors.add('AI ($ai) must be numeric');
      }
      segments.add(Gs1Segment(ai: ai, value: value, isFixedLength: isFixed));
    }

    if (consumed != trimmed.length) {
      errors.add('Trailing unparsed GS1 content at offset $consumed');
    }

    return Gs1ParseResult(
      segments: List<Gs1Segment>.unmodifiable(segments),
      errors: List<String>.unmodifiable(errors),
    );
  }
}
