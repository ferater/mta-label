/// Placeholder variable, calendar date/SKT, computed field, and counter
/// resolver producing [ResolvedLabel] IR.
library;

import '../ir/resolved_label.dart';
import '../model/computed_field.dart';
import '../model/label_element.dart';
import '../model/template_models.dart';

/// Pure-Dart template placeholder evaluator and [ResolvedLabel] builder.
///
/// Supported placeholders:
/// - `{{fieldName}}` or `{{fieldName|default}}` — resolves from runtime data,
///   variant `fieldValues`, computed fields, base defaults, or inline default
/// - `{{counter:key}}` — resolves from pre-allocated atomic `counterValues[key]`
/// - `{{date:dd.MM.yyyy}}`, `{{date+90d:dd.MM.yyyy}}`, `{{date+6M:dd.MM.yyyy}}`,
///   `{{date+1y:dd.MM.yyyy}}`, `{{date+2w:dd.MM.yyyy}}`, compound offsets
///   (`{{date+1y6M:dd.MM.yyyy}}`), and dynamic field offsets
///   (`{{date+{{raf_omru|90}}d:dd.MM.yyyy}}`)
/// - `{{time:HH:mm}}` — current time formatted with `HH`, `mm`, `ss`
class VariableEngine {
  const VariableEngine();

  /// Innermost-first placeholder regex supporting nested expressions such as
  /// `{{date+{{raf_omru|90}}d:dd.MM.yyyy}}`.
  static final RegExp _tokenRegex = RegExp(r'\{\{([^{}]+)\}\}');

  /// Matches `date`, `date+90d`, `date+6M`, `date+1y`, `date+2w`, `date+1y6M`,
  /// `date-7d`, with optional `:pattern`.
  static final RegExp _dateExprRegex = RegExp(
    r'^date([+-]\d+[dwMy](?:[+-]?\d+[dwMy])*)?(?::(.+))?$',
  );
  static final RegExp _offsetPartRegex = RegExp(r'([+-]?)(\d+)([dwMy])');
  static final RegExp _timeExprRegex = RegExp(r'^time(?::(.+))?$');

  /// Extracts all distinct data variable keys referenced in [elements],
  /// excluding built-in `counter:*`, `date*`, and `time*` expressions.
  ///
  /// When [computedFields] is supplied, any referenced computed field key
  /// automatically expands to include all of its source variable dependencies
  /// (transitively up to 4 levels) so label/print forms prompt for inputs.
  Set<String> extractFieldKeys(
    Iterable<LabelElement> elements, {
    bool printableOnly = false,
    Map<String, ComputedFieldDefinition> computedFields = const {},
  }) {
    final directKeys = <String>{};
    void scan(String input) {
      for (final match in _tokenRegex.allMatches(input)) {
        final expr = match.group(1)!.trim();
        if (expr.startsWith('counter:') ||
            _dateExprRegex.hasMatch(expr) ||
            _timeExprRegex.hasMatch(expr)) {
          continue;
        }
        final pipeIdx = expr.indexOf('|');
        final key = (pipeIdx >= 0 ? expr.substring(0, pipeIdx) : expr).trim();
        if (key.isNotEmpty) directKeys.add(key);
      }
    }

    for (final el in elements) {
      if (printableOnly && (!el.visible || !el.printable)) continue;
      switch (el) {
        case TextElement(:final text):
          scan(text);
        case BarcodeElement(:final data):
          scan(data);
        case TableElement(:final cellData):
          for (final row in cellData) {
            for (final cell in row) {
              scan(cell);
            }
          }
        case ShapeElement() || ImageElement():
          break;
      }
    }

    if (computedFields.isEmpty) return directKeys;

    final all = <String>{...directKeys};
    final queue = <String>[...directKeys];
    var steps = 0;
    while (queue.isNotEmpty && steps < 64) {
      steps++;
      final k = queue.removeLast();
      final def = computedFields[k];
      if (def == null) continue;
      for (final dep in def.referencedVariableKeys) {
        if (all.add(dep)) {
          queue.add(dep);
        }
      }
    }
    return all;
  }

  /// Extracts all distinct counter keys referenced in [elements] AND inside any
  /// referenced [computedFields].
  Set<String> extractCounterKeys(
    Iterable<LabelElement> elements, {
    bool printableOnly = false,
    Map<String, ComputedFieldDefinition> computedFields = const {},
  }) {
    final keys = <String>{};
    final fieldKeys = <String>{};

    void scan(String input) {
      for (final match in _tokenRegex.allMatches(input)) {
        final expr = match.group(1)!.trim();
        if (expr.startsWith('counter:')) {
          final key = expr.substring('counter:'.length).trim();
          if (key.isNotEmpty) keys.add(key);
          continue;
        }
        if (_dateExprRegex.hasMatch(expr) || _timeExprRegex.hasMatch(expr)) {
          continue;
        }
        final pipeIdx = expr.indexOf('|');
        final fKey = (pipeIdx >= 0 ? expr.substring(0, pipeIdx) : expr).trim();
        if (fKey.isNotEmpty) fieldKeys.add(fKey);
      }
    }

    for (final el in elements) {
      if (printableOnly && (!el.visible || !el.printable)) continue;
      switch (el) {
        case TextElement(:final text):
          scan(text);
        case BarcodeElement(:final data):
          scan(data);
        case TableElement(:final cellData):
          for (final row in cellData) {
            for (final cell in row) {
              scan(cell);
            }
          }
        case ShapeElement() || ImageElement():
          break;
      }
    }

    if (computedFields.isNotEmpty) {
      final visited = <String>{};
      final queue = <String>[...fieldKeys];
      while (queue.isNotEmpty) {
        final k = queue.removeLast();
        if (!visited.add(k)) continue;
        final def = computedFields[k];
        if (def == null) continue;
        keys.addAll(def.referencedCounterKeys);
        queue.addAll(def.referencedVariableKeys);
      }
    }

    return keys;
  }

  /// Returns whether [element] contains at least one `{{variable}}` or
  /// `{{counter:...}}` placeholder eligible for print-time prompting.
  bool hasPromptablePlaceholders(
    LabelElement element, {
    Map<String, ComputedFieldDefinition> computedFields = const {},
  }) =>
      extractFieldKeys([element], computedFields: computedFields).isNotEmpty ||
      extractCounterKeys([element], computedFields: computedFields).isNotEmpty;

  /// Extracts all variable keys from visible, printable elements with
  /// [LabelElement.promptAtPrint] enabled.
  Set<String> extractPromptFieldKeys(
    Iterable<LabelElement> elements, {
    Map<String, ComputedFieldDefinition> computedFields = const {},
  }) => extractFieldKeys(
    elements.where((e) => e.visible && e.printable && e.promptAtPrint),
    computedFields: computedFields,
  );

  /// Extracts all counter keys from visible, printable elements with
  /// [LabelElement.promptAtPrint] enabled.
  Set<String> extractPromptCounterKeys(
    Iterable<LabelElement> elements, {
    Map<String, ComputedFieldDefinition> computedFields = const {},
  }) => extractCounterKeys(
    elements.where((e) => e.visible && e.printable && e.promptAtPrint),
    computedFields: computedFields,
  );

  /// Evaluates a single [ComputedFieldPart] into its transformed output string.
  String evaluateComputedPart(
    ComputedFieldPart part, {
    Map<String, String> fields = const {},
    Map<String, String> counterValues = const {},
    DateTime? now,
  }) {
    final current = now ?? DateTime.now();
    final raw = switch (part.source) {
      ComputedPartSource.variable => fields[part.value.trim()] ?? '',
      ComputedPartSource.counter =>
        counterValues[part.value.trim()] ?? '',
      ComputedPartSource.literal => part.value,
      ComputedPartSource.date => _evaluateDatePartSpec(part.value, current),
    };
    return part.applyTransform(raw);
  }

  /// Evaluates a single [ComputedFieldDefinition] to its concatenated string,
  /// applying optional [ComputedFieldDefinition.separator] and
  /// [ComputedFieldDefinition.ignoreEmptyValues].
  String evaluateComputedField(
    ComputedFieldDefinition def, {
    Map<String, String> fields = const {},
    Map<String, String> counterValues = const {},
    DateTime? now,
  }) {
    final values = <String>[];
    for (final part in def.parts) {
      final rendered = evaluateComputedPart(
        part,
        fields: fields,
        counterValues: counterValues,
        now: now,
      );
      if (def.ignoreEmptyValues && rendered.isEmpty) continue;
      values.add(rendered);
    }
    return values.join(def.separator);
  }

  /// Evaluates all [computedFields] (up to 3 passes for chained computed fields)
  /// and returns a merged field map where explicit non-empty manual overrides in
  /// [fields] take precedence over computed values.
  Map<String, String> resolveFieldsWithComputed({
    Map<String, String> fields = const {},
    Map<String, ComputedFieldDefinition> computedFields = const {},
    Map<String, String> counterValues = const {},
    DateTime? now,
  }) {
    if (computedFields.isEmpty) return fields;
    final current = now ?? DateTime.now();
    final merged = Map<String, String>.from(fields);

    for (var pass = 0; pass < 3; pass++) {
      var changed = false;
      for (final entry in computedFields.entries) {
        final key = entry.key;
        final manual = fields[key];
        if (manual != null && manual.isNotEmpty) {
          continue; // Manual override wins
        }
        final computed = evaluateComputedField(
          entry.value,
          fields: merged,
          counterValues: counterValues,
          now: current,
        );
        if (merged[key] != computed) {
          merged[key] = computed;
          changed = true;
        }
      }
      if (!changed) break;
    }
    return merged;
  }

  /// Evaluates all `{{...}}` placeholders inside [templateString], supporting
  /// up to 4 bounded passes so nested expressions like
  /// `{{date+{{raf_omru|90}}d:dd.MM.yyyy}}` and computed fields resolve cleanly.
  String evaluate(
    String templateString, {
    Map<String, String> fields = const {},
    Map<String, ComputedFieldDefinition> computedFields = const {},
    Map<String, String> counterValues = const {},
    DateTime? now,
  }) {
    if (!templateString.contains('{{')) return templateString;
    final current = now ?? DateTime.now();
    final resolvedFields = resolveFieldsWithComputed(
      fields: fields,
      computedFields: computedFields,
      counterValues: counterValues,
      now: current,
    );

    var result = templateString;
    for (var pass = 0; pass < 4 && result.contains('{{'); pass++) {
      final next = result.replaceAllMapped(_tokenRegex, (match) {
        final raw = match.group(1)!.trim();

        if (raw.startsWith('counter:')) {
          final key = raw.substring('counter:'.length).trim();
          return counterValues[key] ?? match.group(0)!;
        }

        final dateMatch = _dateExprRegex.firstMatch(raw);
        if (dateMatch != null) {
          final offsetSpec = dateMatch.group(1);
          final pattern = dateMatch.group(2) ?? 'dd.MM.yyyy';
          final target = _applyCalendarOffsets(current, offsetSpec);
          return _formatDateTime(target, pattern);
        }

        final timeMatch = _timeExprRegex.firstMatch(raw);
        if (timeMatch != null) {
          final pattern = timeMatch.group(1) ?? 'HH:mm';
          return _formatDateTime(current, pattern);
        }

        final pipeIdx = raw.indexOf('|');
        final fieldKey = (pipeIdx >= 0 ? raw.substring(0, pipeIdx) : raw).trim();
        final inlineDefault =
            pipeIdx >= 0 ? raw.substring(pipeIdx + 1) : '';
        final bound = resolvedFields[fieldKey];
        if (bound != null && bound.isNotEmpty) return bound;
        return inlineDefault;
      });
      if (next == result) break;
      result = next;
    }
    return result;
  }

  /// Returns all distinct candidate field keys on [base] that can be pinned to
  /// appear in Print History summary badges and per-template dynamic columns.
  ///
  /// Includes computed fields, template variables referenced by any element,
  /// and base default field keys (sorted alphabetically).
  List<String> extractHistoryCandidateFields(BaseTemplate base) {
    final keys = <String>{
      ...base.computedFields.keys,
      ...extractFieldKeys(
        base.orderedElements,
        computedFields: base.computedFields,
      ),
      ...base.defaultFieldValues.keys,
    }..removeWhere((k) => k.trim().isEmpty);
    final sorted = keys.toList()..sort();
    return List<String>.unmodifiable(sorted);
  }

  /// Builds an immutable print-time audit snapshot containing all resolved
  /// field values actually printed on the label: Base defaults + Variant
  /// values + Runtime overrides + evaluated Computed Fields + any nested
  /// `{{date...}}`/`{{time...}}` expressions inside field values.
  Map<String, String> buildPrintDataSnapshot({
    required EffectiveTemplate effective,
    Map<String, String> runtimeData = const {},
    Map<String, String> counterValues = const {},
    DateTime? now,
  }) {
    final current = now ?? DateTime.now();
    final rawMerged = <String, String>{
      ...effective.baseTemplate.defaultFieldValues,
      ...?effective.variant?.fieldValues,
      ...runtimeData,
    };
    final computedFields = effective.baseTemplate.computedFields;
    final withComputed = resolveFieldsWithComputed(
      fields: rawMerged,
      computedFields: computedFields,
      counterValues: counterValues,
      now: current,
    );

    final snapshot = <String, String>{};
    for (final entry in withComputed.entries) {
      final evaluated = entry.value.contains('{{')
          ? evaluate(
              entry.value,
              fields: withComputed,
              computedFields: computedFields,
              counterValues: counterValues,
              now: current,
            )
          : entry.value;
      if (evaluated.isNotEmpty) {
        snapshot[entry.key] = evaluated;
      }
    }
    return Map<String, String>.unmodifiable(snapshot);
  }

  /// Produces a flat [ResolvedLabel] IR from an [EffectiveTemplate] and bound data.
  ResolvedLabel buildResolvedLabel({
    required EffectiveTemplate effective,
    Map<String, String> runtimeData = const {},
    Map<String, String> counterValues = const {},
    int copies = 1,
    DateTime? now,
  }) {
    final mergedFields = <String, String>{
      ...effective.baseTemplate.defaultFieldValues,
      ...?effective.variant?.fieldValues,
      ...runtimeData,
    };
    final computedFields = effective.baseTemplate.computedFields;

    final resolved = <ResolvedElement>[];
    for (final el in effective.elements) {
      if (!el.visible || !el.printable) continue;
      switch (el) {
        case TextElement():
          resolved.add(
            ResolvedText(
              id: el.id,
              xUm: el.xUm,
              yUm: el.yUm,
              widthUm: el.widthUm,
              heightUm: el.heightUm,
              rotation: el.rotation,
              rotationDegrees: el.rotationDegrees,
              text: evaluate(
                el.text,
                fields: mergedFields,
                computedFields: computedFields,
                counterValues: counterValues,
                now: now,
              ),
              fontFamily: el.fontFamily,
              fontSizePt: el.fontSizePt,
              bold: el.bold,
              italic: el.italic,
              alignment: el.alignment,
              wordWrap: el.wordWrap,
              maxLines: el.maxLines,
              invertColors: el.invertColors,
            ),
          );
        case BarcodeElement():
          resolved.add(
            ResolvedBarcode(
              id: el.id,
              xUm: el.xUm,
              yUm: el.yUm,
              widthUm: el.widthUm,
              heightUm: el.heightUm,
              rotation: el.rotation,
              rotationDegrees: el.rotationDegrees,
              symbology: el.symbology,
              data: evaluate(
                el.data,
                fields: mergedFields,
                computedFields: computedFields,
                counterValues: counterValues,
                now: now,
              ),
              showHumanReadable: el.showHumanReadable,
              humanReadableFontSizePt: el.humanReadableFontSizePt,
              humanReadableBold: el.humanReadableBold,
              humanReadableAlignment: el.humanReadableAlignment,
              moduleWidthDots: el.moduleWidthDots,
              qrErrorCorrection: el.qrErrorCorrection,
            ),
          );
        case ShapeElement():
          resolved.add(
            ResolvedShape(
              id: el.id,
              xUm: el.xUm,
              yUm: el.yUm,
              widthUm: el.widthUm,
              heightUm: el.heightUm,
              rotation: el.rotation,
              rotationDegrees: el.rotationDegrees,
              shapeKind: el.shapeKind,
              strokeWidthUm: el.strokeWidthUm,
              filled: el.filled,
              cornerRadiusUm: el.cornerRadiusUm,
            ),
          );
        case ImageElement():
          resolved.add(
            ResolvedImage(
              id: el.id,
              xUm: el.xUm,
              yUm: el.yUm,
              widthUm: el.widthUm,
              heightUm: el.heightUm,
              rotation: el.rotation,
              rotationDegrees: el.rotationDegrees,
              assetId: el.assetId,
              base64Data: el.base64Data,
              ditheringMode: el.ditheringMode,
              threshold: el.threshold,
            ),
          );
        case TableElement():
          resolved.add(
            ResolvedTable(
              id: el.id,
              xUm: el.xUm,
              yUm: el.yUm,
              widthUm: el.widthUm,
              heightUm: el.heightUm,
              rotation: el.rotation,
              rotationDegrees: el.rotationDegrees,
              rows: el.rows,
              columns: el.columns,
              cellData: el.cellData
                  .map(
                    (row) => row
                        .map(
                          (cell) => evaluate(
                            cell,
                            fields: mergedFields,
                            computedFields: computedFields,
                            counterValues: counterValues,
                            now: now,
                          ),
                        )
                        .toList(growable: false),
                  )
                  .toList(growable: false),
              borderWidthUm: el.borderWidthUm,
              fontFamily: el.fontFamily,
              fontSizePt: el.fontSizePt,
            ),
          );
      }
    }

    return ResolvedLabel(
      media: effective.baseTemplate.media,
      elements: resolved,
      copies: copies,
      templateName: effective.baseTemplate.name,
      variantSku: effective.variant?.sku ?? '',
    );
  }

  String _evaluateDatePartSpec(String spec, DateTime current) {
    final trimmed = spec.trim();
    if (trimmed.isEmpty) return _formatDateTime(current, 'dd.MM.yyyy');
    final asDateExpr = trimmed.startsWith('date')
        ? trimmed
        : (trimmed.startsWith('+') ||
                  trimmed.startsWith('-') ||
                  trimmed.startsWith(':')
              ? 'date$trimmed'
              : 'date:$trimmed');
    final match = _dateExprRegex.firstMatch(asDateExpr);
    if (match == null) return _formatDateTime(current, trimmed);
    final target = _applyCalendarOffsets(current, match.group(1));
    final pattern = match.group(2) ?? 'dd.MM.yyyy';
    return _formatDateTime(target, pattern);
  }

  /// Applies calendar-accurate year (`y`), month (`M`), week (`w`), and day (`d`)
  /// offsets (clamping end-of-month days cleanly, e.g. Jan 31 + 1M -> Feb 28/29).
  DateTime _applyCalendarOffsets(DateTime base, String? offsetSpec) {
    if (offsetSpec == null || offsetSpec.isEmpty) return base;
    var year = base.year;
    var month = base.month;
    final day = base.day;
    var extraDays = 0;

    var currentSign = 1;
    for (final m in _offsetPartRegex.allMatches(offsetSpec)) {
      final rawSign = m.group(1) ?? '';
      if (rawSign == '-') {
        currentSign = -1;
      } else if (rawSign == '+') {
        currentSign = 1;
      }
      final amount = int.parse(m.group(2)!) * currentSign;
      final unit = m.group(3)!;
      switch (unit) {
        case 'y':
          year += amount;
        case 'M':
          final totalMonths = (year * 12 + (month - 1)) + amount;
          year = totalMonths ~/ 12;
          var rem = totalMonths % 12;
          if (rem < 0) {
            rem += 12;
            year -= 1;
          }
          month = rem + 1;
        case 'w':
          extraDays += amount * 7;
        case 'd':
          extraDays += amount;
      }
    }

    final maxDay = _daysInMonth(year, month);
    final clampedDay = day > maxDay ? maxDay : day;
    var result = base.isUtc
        ? DateTime.utc(
            year,
            month,
            clampedDay,
            base.hour,
            base.minute,
            base.second,
            base.millisecond,
            base.microsecond,
          )
        : DateTime(
            year,
            month,
            clampedDay,
            base.hour,
            base.minute,
            base.second,
            base.millisecond,
            base.microsecond,
          );
    if (extraDays != 0) {
      result = result.add(Duration(days: extraDays));
    }
    return result;
  }

  static int _daysInMonth(int year, int month) {
    // Day 0 of next month is the last day of `month`.
    return DateTime.utc(year, month + 1, 0).day;
  }

  String _formatDateTime(DateTime dt, String pattern) {
    final yyyy = dt.year.toString().padLeft(4, '0');
    final yy = yyyy.substring(2);
    final mm = dt.month.toString().padLeft(2, '0');
    final dd = dt.day.toString().padLeft(2, '0');
    final hh = dt.hour.toString().padLeft(2, '0');
    final min = dt.minute.toString().padLeft(2, '0');
    final ss = dt.second.toString().padLeft(2, '0');
    return pattern
        .replaceAll('yyyy', yyyy)
        .replaceAll('yy', yy)
        .replaceAll('MM', mm)
        .replaceAll('dd', dd)
        .replaceAll('HH', hh)
        .replaceAll('mm', min)
        .replaceAll('ss', ss);
  }
}
