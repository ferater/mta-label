/// Atomic serial number counter definition and formatting rules.
library;

/// Ownership scope for an auto-incrementing serial counter.
enum CounterScope {
  global,
  base,
  variant;

  static CounterScope fromName(String value) {
    return CounterScope.values.firstWhere(
      (e) => e.name == value,
      orElse: () => CounterScope.variant,
    );
  }
}

/// Immutable default formatting & start-value configuration for a counter key
/// stored on a [BaseTemplate].
class CounterConfig {
  const CounterConfig({
    this.startValue = 1,
    this.step = 1,
    this.padWidth = 5,
    this.prefix = '',
    this.suffix = '',
  }) : assert(step >= 1, 'step must be >= 1'),
       assert(padWidth >= 0, 'padWidth must be >= 0');

  /// First numeric value used when this counter has not been printed yet.
  final int startValue;
  final int step;
  final int padWidth;
  final String prefix;
  final String suffix;

  /// Formats [value] using [prefix], [padWidth], and [suffix].
  String formatValue(int value) {
    final digits = padWidth > 0
        ? value.toString().padLeft(padWidth, '0')
        : value.toString();
    return '$prefix$digits$suffix';
  }

  /// Inverse of [formatValue] — strips configured [prefix] and [suffix] and
  /// parses the integer value, returning `null` if [formatted] does not match.
  int? parseFormattedValue(String formatted) {
    var body = formatted.trim();
    if (prefix.isNotEmpty) {
      if (!body.startsWith(prefix)) return null;
      body = body.substring(prefix.length);
    }
    if (suffix.isNotEmpty) {
      if (!body.endsWith(suffix)) return null;
      body = body.substring(0, body.length - suffix.length);
    }
    if (body.isEmpty) return null;
    return int.tryParse(body);
  }

  CounterConfig copyWith({
    int? startValue,
    int? step,
    int? padWidth,
    String? prefix,
    String? suffix,
  }) {
    return CounterConfig(
      startValue: startValue ?? this.startValue,
      step: step ?? this.step,
      padWidth: padWidth ?? this.padWidth,
      prefix: prefix ?? this.prefix,
      suffix: suffix ?? this.suffix,
    );
  }

  Map<String, Object?> toJson() => {
    'startValue': startValue,
    'step': step,
    'padWidth': padWidth,
    'prefix': prefix,
    'suffix': suffix,
  };

  factory CounterConfig.fromJson(Map<String, Object?> json) {
    final rawStep = (json['step'] as num?)?.toInt() ?? 1;
    final rawPad = (json['padWidth'] as num?)?.toInt() ?? 5;
    return CounterConfig(
      startValue: (json['startValue'] as num?)?.toInt() ?? 1,
      step: rawStep < 1 ? 1 : rawStep,
      padWidth: rawPad < 0 ? 0 : rawPad,
      prefix: (json['prefix'] as String?) ?? '',
      suffix: (json['suffix'] as String?) ?? '',
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CounterConfig &&
          startValue == other.startValue &&
          step == other.step &&
          padWidth == other.padWidth &&
          prefix == other.prefix &&
          suffix == other.suffix;

  @override
  int get hashCode => Object.hash(startValue, step, padWidth, prefix, suffix);
}

/// Immutable serial counter definition.
class SerialCounter {
  const SerialCounter({
    required this.id,
    required this.key,
    required this.scope,
    required this.currentValue,
    required this.updatedAt,
    this.scopeRefId,
    this.step = 1,
    this.padWidth = 0,
    this.prefix = '',
    this.suffix = '',
  }) : assert(step >= 1, 'step must be >= 1'),
       assert(padWidth >= 0, 'padWidth must be >= 0');

  final String id;

  /// Placeholder key used inside templates, e.g. `{{counter:serial}}`.
  final String key;

  final CounterScope scope;

  /// Base template ID (when [scope] == [CounterScope.base]) or Variant ID
  /// (when [scope] == [CounterScope.variant]). Null when [CounterScope.global].
  final String? scopeRefId;

  final int currentValue;
  final int step;
  final int padWidth;
  final String prefix;
  final String suffix;
  final DateTime updatedAt;

  /// Formats a numeric counter value using [prefix], [padWidth], and [suffix].
  String formatValue(int value) {
    final digits = padWidth > 0
        ? value.toString().padLeft(padWidth, '0')
        : value.toString();
    return '$prefix$digits$suffix';
  }

  SerialCounter copyWith({
    String? key,
    CounterScope? scope,
    String? scopeRefId,
    int? currentValue,
    int? step,
    int? padWidth,
    String? prefix,
    String? suffix,
    DateTime? updatedAt,
  }) {
    return SerialCounter(
      id: id,
      key: key ?? this.key,
      scope: scope ?? this.scope,
      scopeRefId: scopeRefId ?? this.scopeRefId,
      currentValue: currentValue ?? this.currentValue,
      step: step ?? this.step,
      padWidth: padWidth ?? this.padWidth,
      prefix: prefix ?? this.prefix,
      suffix: suffix ?? this.suffix,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, Object?> toJson() => {
    'id': id,
    'key': key,
    'scope': scope.name,
    'scopeRefId': scopeRefId,
    'currentValue': currentValue,
    'step': step,
    'padWidth': padWidth,
    'prefix': prefix,
    'suffix': suffix,
    'updatedAt': updatedAt.toUtc().toIso8601String(),
  };

  factory SerialCounter.fromJson(Map<String, Object?> json) {
    return SerialCounter(
      id: json['id'] as String,
      key: json['key'] as String,
      scope: CounterScope.fromName((json['scope'] as String?) ?? 'variant'),
      scopeRefId: json['scopeRefId'] as String?,
      currentValue: (json['currentValue'] as num?)?.toInt() ?? 0,
      step: (json['step'] as num?)?.toInt() ?? 1,
      padWidth: (json['padWidth'] as num?)?.toInt() ?? 0,
      prefix: (json['prefix'] as String?) ?? '',
      suffix: (json['suffix'] as String?) ?? '',
      updatedAt: json['updatedAt'] != null
          ? DateTime.parse(json['updatedAt'] as String)
          : DateTime.now().toUtc(),
    );
  }
}

/// Parses starting integer counter values from a persisted
/// `PrintJobRecord.counterRangeUsed` summary string such as:
/// - `'sira:0009'` -> `{'sira': 9}`
/// - `'serial:SN-0100..SN-0104, batch:001..003'` -> `{'serial': 100, 'batch': 1}`
///
/// Uses [configs] when provided to strip configured `prefix` and `suffix`.
Map<String, int> parseCounterStartValuesFromRange(
  String? counterRangeUsed, {
  Map<String, CounterConfig> configs = const {},
}) {
  if (counterRangeUsed == null || counterRangeUsed.trim().isEmpty) {
    return const {};
  }
  final result = <String, int>{};
  for (final rawSegment in counterRangeUsed.split(',')) {
    final segment = rawSegment.trim();
    final colonIdx = segment.indexOf(':');
    if (colonIdx <= 0 || colonIdx >= segment.length - 1) continue;
    final key = segment.substring(0, colonIdx).trim();
    final rangePart = segment.substring(colonIdx + 1).trim();
    if (key.isEmpty || rangePart.isEmpty) continue;
    final firstFormatted = rangePart.split('..').first.trim();
    final config = configs[key];
    final parsed =
        config?.parseFormattedValue(firstFormatted) ??
        int.tryParse(firstFormatted);
    if (parsed != null) {
      result[key] = parsed;
    }
  }
  return Map<String, int>.unmodifiable(result);
}
