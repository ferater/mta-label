/// Placeholder variable, date/time, and counter resolver producing [ResolvedLabel] IR.
library;

import '../ir/resolved_label.dart';
import '../model/label_element.dart';
import '../model/template_models.dart';

/// Pure-Dart template placeholder evaluator and [ResolvedLabel] builder.
///
/// Supported placeholders:
/// - `{{fieldName}}` — resolves from runtime data row, then variant `fieldValues`
/// - `{{counter:key}}` — resolves from pre-allocated atomic `counterValues[key]`
/// - `{{date:dd.MM.yyyy}}` or `{{date+30d:dd.MM.yyyy}}` — dynamic date with optional day offset
/// - `{{time:HH:mm}}` — current time formatted with `HH`, `mm`, `ss`
class VariableEngine {
  const VariableEngine();

  static final RegExp _tokenRegex = RegExp(r'\{\{([^}]+)\}\}');
  static final RegExp _dateExprRegex = RegExp(
    r'^date([+-]\d+d)?(?::(.+))?$',
  );
  static final RegExp _timeExprRegex = RegExp(r'^time(?::(.+))?$');

  /// Extracts all distinct data variable keys referenced in [elements],
  /// excluding built-in `counter:*`, `date*`, and `time*` expressions.
  /// Supports inline default syntax `{{key|defaultValue}}` -> returns `key`.
  /// When [printableOnly] is true, ignores hidden or non-printable elements.
  Set<String> extractFieldKeys(
    Iterable<LabelElement> elements, {
    bool printableOnly = false,
  }) {
    final keys = <String>{};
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
        if (key.isNotEmpty) keys.add(key);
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
    return keys;
  }

  /// Extracts all distinct counter keys referenced in [elements].
  /// When [printableOnly] is true, ignores hidden or non-printable elements.
  Set<String> extractCounterKeys(
    Iterable<LabelElement> elements, {
    bool printableOnly = false,
  }) {
    final keys = <String>{};
    void scan(String input) {
      for (final match in _tokenRegex.allMatches(input)) {
        final expr = match.group(1)!.trim();
        if (expr.startsWith('counter:')) {
          final key = expr.substring('counter:'.length).trim();
          if (key.isNotEmpty) keys.add(key);
        }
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
    return keys;
  }

  /// Returns whether [element] contains at least one `{{variable}}` or
  /// `{{counter:...}}` placeholder eligible for print-time prompting.
  bool hasPromptablePlaceholders(LabelElement element) =>
      extractFieldKeys([element]).isNotEmpty ||
      extractCounterKeys([element]).isNotEmpty;

  /// Extracts all variable keys from visible, printable elements with
  /// [LabelElement.promptAtPrint] enabled.
  Set<String> extractPromptFieldKeys(Iterable<LabelElement> elements) =>
      extractFieldKeys(
        elements.where((e) => e.visible && e.printable && e.promptAtPrint),
      );

  /// Extracts all counter keys from visible, printable elements with
  /// [LabelElement.promptAtPrint] enabled.
  Set<String> extractPromptCounterKeys(Iterable<LabelElement> elements) =>
      extractCounterKeys(
        elements.where((e) => e.visible && e.printable && e.promptAtPrint),
      );

  /// Evaluates all `{{...}}` placeholders inside [templateString], supporting
  /// up to 3 bounded passes so field values may themselves embed date/counter
  /// expressions (e.g. `Şekerpare ({{date+10d:dd.MM.yyyy}})`).
  String evaluate(
    String templateString, {
    Map<String, String> fields = const {},
    Map<String, String> counterValues = const {},
    DateTime? now,
  }) {
    if (!templateString.contains('{{')) return templateString;
    final current = now ?? DateTime.now();

    var result = templateString;
    for (var pass = 0; pass < 3 && result.contains('{{'); pass++) {
      final next = result.replaceAllMapped(_tokenRegex, (match) {
        final raw = match.group(1)!.trim();

        if (raw.startsWith('counter:')) {
          final key = raw.substring('counter:'.length).trim();
          return counterValues[key] ?? match.group(0)!;
        }

        final dateMatch = _dateExprRegex.firstMatch(raw);
        if (dateMatch != null) {
          final offsetStr = dateMatch.group(1);
          final pattern = dateMatch.group(2) ?? 'dd.MM.yyyy';
          var target = current;
          if (offsetStr != null) {
            final days = int.parse(
              offsetStr.substring(0, offsetStr.length - 1),
            );
            target = target.add(Duration(days: days));
          }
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
        final bound = fields[fieldKey];
        if (bound != null && bound.isNotEmpty) return bound;
        return inlineDefault;
      });
      if (next == result) break;
      result = next;
    }
    return result;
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
