/// Immutable Computed (Derived) Field model for visual no-code concatenation
/// and string/date/counter transformations (e.g. building `lot_no = 261203503`
/// from `uretim_yili`, `uretim_ayi`, `urun_kodu`, and `sira_no`).
library;

/// Where a [ComputedFieldPart] obtains its raw string before transformation.
enum ComputedPartSource {
  variable,
  date,
  counter,
  literal;

  static ComputedPartSource fromName(String value) =>
      ComputedPartSource.values.firstWhere(
        (e) => e.name == value,
        orElse: () => ComputedPartSource.variable,
      );
}

/// Transformation applied to a single [ComputedFieldPart]'s raw string value.
enum ComputedPartTransform {
  none,
  left,
  right,
  slice,
  digitsOnly,
  lettersOnly,
  padLeft,
  upper,
  lower,
  trim,
  removePrefix;

  static ComputedPartTransform fromName(String value) =>
      ComputedPartTransform.values.firstWhere(
        (e) => e.name == value,
        orElse: () => ComputedPartTransform.none,
      );
}

/// Single immutable building block of a [ComputedFieldDefinition].
class ComputedFieldPart {
  const ComputedFieldPart({
    required this.source,
    required this.value,
    this.transform = ComputedPartTransform.none,
    this.paramInt = 2,
    this.paramInt2 = 0,
    this.paramText = '0',
  });

  final ComputedPartSource source;

  /// Meaning depends on [source]:
  /// - `variable`: variable key (e.g. `'urun_kodu'`)
  /// - `date`: date expression after `date` (e.g. `':yy'`, `'+90d:dd.MM.yyyy'`, or `'yy'`)
  /// - `counter`: counter key (e.g. `'sira'`)
  /// - `literal`: fixed text (e.g. `'-'`, `'LOT'`)
  final String value;

  final ComputedPartTransform transform;

  /// Primary integer parameter (`left(n)`, `right(n)`, `slice(start, ...)`, `padLeft(width)`).
  final int paramInt;

  /// Secondary integer parameter (`slice` length; `<= 0` slices to end of string).
  final int paramInt2;

  /// Text parameter (`padLeft` fill character, or prefix to strip for `removePrefix`).
  final String paramText;

  static final RegExp _nonDigitRegex = RegExp(r'[^0-9]');
  static final RegExp _nonLetterRegex = RegExp(r'[^a-zA-ZÇĞİÖŞÜçğıöşü]');

  /// Applies [transform] purely to [raw] without throwing on short/empty inputs.
  String applyTransform(String raw) {
    switch (transform) {
      case ComputedPartTransform.none:
        return raw;
      case ComputedPartTransform.left:
        final n = paramInt.clamp(0, raw.length);
        return raw.substring(0, n);
      case ComputedPartTransform.right:
        final n = paramInt.clamp(0, raw.length);
        return raw.substring(raw.length - n);
      case ComputedPartTransform.slice:
        final start = paramInt.clamp(0, raw.length);
        if (paramInt2 <= 0) return raw.substring(start);
        final end = (start + paramInt2).clamp(start, raw.length);
        return raw.substring(start, end);
      case ComputedPartTransform.digitsOnly:
        return raw.replaceAll(_nonDigitRegex, '');
      case ComputedPartTransform.lettersOnly:
        return raw.replaceAll(_nonLetterRegex, '');
      case ComputedPartTransform.padLeft:
        final width = paramInt < 0 ? 0 : paramInt;
        final padChar = paramText.isEmpty ? '0' : paramText[0];
        return raw.padLeft(width, padChar);
      case ComputedPartTransform.upper:
        return raw.toUpperCase();
      case ComputedPartTransform.lower:
        return raw.toLowerCase();
      case ComputedPartTransform.trim:
        return raw.trim();
      case ComputedPartTransform.removePrefix:
        if (paramText.isNotEmpty && raw.startsWith(paramText)) {
          return raw.substring(paramText.length);
        }
        return raw;
    }
  }

  ComputedFieldPart copyWith({
    ComputedPartSource? source,
    String? value,
    ComputedPartTransform? transform,
    int? paramInt,
    int? paramInt2,
    String? paramText,
  }) {
    return ComputedFieldPart(
      source: source ?? this.source,
      value: value ?? this.value,
      transform: transform ?? this.transform,
      paramInt: paramInt ?? this.paramInt,
      paramInt2: paramInt2 ?? this.paramInt2,
      paramText: paramText ?? this.paramText,
    );
  }

  Map<String, Object?> toJson() => {
    'source': source.name,
    'value': value,
    'transform': transform.name,
    'paramInt': paramInt,
    'paramInt2': paramInt2,
    'paramText': paramText,
  };

  factory ComputedFieldPart.fromJson(Map<String, Object?> json) =>
      ComputedFieldPart(
        source: ComputedPartSource.fromName(
          (json['source'] as String?) ?? 'variable',
        ),
        value: (json['value'] as String?) ?? '',
        transform: ComputedPartTransform.fromName(
          (json['transform'] as String?) ?? 'none',
        ),
        paramInt: (json['paramInt'] as num?)?.toInt() ?? 2,
        paramInt2: (json['paramInt2'] as num?)?.toInt() ?? 0,
        paramText: (json['paramText'] as String?) ?? '0',
      );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ComputedFieldPart &&
          source == other.source &&
          value == other.value &&
          transform == other.transform &&
          paramInt == other.paramInt &&
          paramInt2 == other.paramInt2 &&
          paramText == other.paramText;

  @override
  int get hashCode =>
      Object.hash(source, value, transform, paramInt, paramInt2, paramText);
}

/// Named computed field composed of ordered [ComputedFieldPart] blocks.
class ComputedFieldDefinition {
  ComputedFieldDefinition({
    required this.key,
    this.label = '',
    required List<ComputedFieldPart> parts,
    this.separator = '',
    this.ignoreEmptyValues = true,
  }) : parts = List<ComputedFieldPart>.unmodifiable(parts);

  /// Placeholder name referenced as `{{key}}` (e.g. `'lot_no'`).
  final String key;

  /// Optional human-friendly Turkish description / display label.
  final String label;

  /// Ordered concatenation blocks producing the computed string.
  final List<ComputedFieldPart> parts;

  /// Optional delimiter inserted between consecutive parts (e.g. `'-'`, `'/'`).
  final String separator;

  /// When true, empty part results are omitted instead of producing consecutive
  /// separators.
  final bool ignoreEmptyValues;

  /// All variable keys referenced by this definition's parts.
  Set<String> get referencedVariableKeys => {
    for (final p in parts)
      if (p.source == ComputedPartSource.variable && p.value.trim().isNotEmpty)
        p.value.trim(),
  };

  /// All counter keys referenced by this definition's parts.
  Set<String> get referencedCounterKeys => {
    for (final p in parts)
      if (p.source == ComputedPartSource.counter && p.value.trim().isNotEmpty)
        p.value.trim(),
  };

  ComputedFieldDefinition copyWith({
    String? key,
    String? label,
    List<ComputedFieldPart>? parts,
    String? separator,
    bool? ignoreEmptyValues,
  }) {
    return ComputedFieldDefinition(
      key: key ?? this.key,
      label: label ?? this.label,
      parts: parts ?? this.parts,
      separator: separator ?? this.separator,
      ignoreEmptyValues: ignoreEmptyValues ?? this.ignoreEmptyValues,
    );
  }

  Map<String, Object?> toJson() => {
    'key': key,
    'label': label,
    'parts': [for (final p in parts) p.toJson()],
    'separator': separator,
    'ignoreEmptyValues': ignoreEmptyValues,
  };

  factory ComputedFieldDefinition.fromJson(Map<String, Object?> json) {
    final rawParts = (json['parts'] as List?) ?? const [];
    return ComputedFieldDefinition(
      key: (json['key'] as String?) ?? '',
      label: (json['label'] as String?) ?? '',
      parts: [
        for (final item in rawParts)
          ComputedFieldPart.fromJson((item as Map).cast<String, Object?>()),
      ],
      separator: (json['separator'] as String?) ?? '',
      ignoreEmptyValues: (json['ignoreEmptyValues'] as bool?) ?? true,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! ComputedFieldDefinition) return false;
    if (key != other.key ||
        label != other.label ||
        separator != other.separator ||
        ignoreEmptyValues != other.ignoreEmptyValues ||
        parts.length != other.parts.length) {
      return false;
    }
    for (var i = 0; i < parts.length; i++) {
      if (parts[i] != other.parts[i]) return false;
    }
    return true;
  }

  @override
  int get hashCode => Object.hash(
    key,
    label,
    separator,
    ignoreEmptyValues,
    Object.hashAll(parts),
  );
}
