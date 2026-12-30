/// Immutable BaseTemplate, ProductVariant, and resolved EffectiveTemplate models.
library;

import 'computed_field.dart';
import 'label_element.dart';
import 'media_spec.dart';
import 'serial_counter.dart';

/// Canonical Base Label Template shared across product variants.
class BaseTemplate {
  BaseTemplate({
    required this.id,
    required this.name,
    required this.media,
    required Map<String, LabelElement> elements,
    required List<String> elementOrder,
    required this.createdAt,
    required this.updatedAt,
    this.description = '',
    this.defaultPrinterId,
    Map<String, String> defaultFieldValues = const {},
    Map<String, CounterConfig> counterDefaults = const {},
    Map<String, ComputedFieldDefinition> computedFields = const {},
    List<String> historyVisibleFields = const [],
    this.version = 1,
  }) : elements = Map<String, LabelElement>.unmodifiable(elements),
       elementOrder = List<String>.unmodifiable(elementOrder),
       defaultFieldValues = Map<String, String>.unmodifiable(
         defaultFieldValues,
       ),
       counterDefaults = Map<String, CounterConfig>.unmodifiable(
         counterDefaults,
       ),
       computedFields = Map<String, ComputedFieldDefinition>.unmodifiable(
         computedFields,
       ),
       historyVisibleFields = List<String>.unmodifiable(historyVisibleFields);

  final String id;
  final String name;
  final String description;
  final String? defaultPrinterId;
  final MediaSpec media;
  final Map<String, LabelElement> elements;
  final List<String> elementOrder;

  /// Default placeholder values used in Base preview and as fallback when a
  /// ProductVariant or print job does not specify a field value.
  final Map<String, String> defaultFieldValues;

  /// Default counter formatting & start-value configs keyed by counter name
  /// (e.g. `'serial'` for `{{counter:serial}}`).
  final Map<String, CounterConfig> counterDefaults;

  /// Named visual computed fields (e.g. `lot_no` derived from year/month/code/seq).
  final Map<String, ComputedFieldDefinition> computedFields;

  /// Ordered field keys pinned to appear in Print History summary badges and
  /// dynamic per-template table columns (configured on the Base template).
  final List<String> historyVisibleFields;
  final int version;
  final DateTime createdAt;
  final DateTime updatedAt;

  /// Ordered list of elements according to [elementOrder].
  List<LabelElement> get orderedElements => [
    for (final id in elementOrder)
      if (elements.containsKey(id)) elements[id]!,
  ];

  BaseTemplate copyWith({
    String? name,
    String? description,
    String? defaultPrinterId,
    bool clearDefaultPrinter = false,
    MediaSpec? media,
    Map<String, LabelElement>? elements,
    List<String>? elementOrder,
    Map<String, String>? defaultFieldValues,
    Map<String, CounterConfig>? counterDefaults,
    Map<String, ComputedFieldDefinition>? computedFields,
    List<String>? historyVisibleFields,
    int? version,
    DateTime? updatedAt,
  }) {
    return BaseTemplate(
      id: id,
      name: name ?? this.name,
      description: description ?? this.description,
      defaultPrinterId: clearDefaultPrinter
          ? null
          : (defaultPrinterId ?? this.defaultPrinterId),
      media: media ?? this.media,
      elements: elements ?? this.elements,
      elementOrder: elementOrder ?? this.elementOrder,
      defaultFieldValues: defaultFieldValues ?? this.defaultFieldValues,
      counterDefaults: counterDefaults ?? this.counterDefaults,
      computedFields: computedFields ?? this.computedFields,
      historyVisibleFields: historyVisibleFields ?? this.historyVisibleFields,
      version: version ?? this.version,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, Object?> toJson() => {
    'id': id,
    'name': name,
    'description': description,
    'defaultPrinterId': defaultPrinterId,
    'media': media.toJson(),
    'elements': elements.map((k, v) => MapEntry(k, v.toJson())),
    'elementOrder': elementOrder,
    'defaultFieldValues': defaultFieldValues,
    'counterDefaults': counterDefaults.map((k, v) => MapEntry(k, v.toJson())),
    'computedFields': computedFields.map((k, v) => MapEntry(k, v.toJson())),
    'historyVisibleFields': historyVisibleFields,
    'version': version,
    'createdAt': createdAt.toUtc().toIso8601String(),
    'updatedAt': updatedAt.toUtc().toIso8601String(),
  };

  factory BaseTemplate.fromJson(Map<String, Object?> json) {
    final rawElements =
        (json['elements'] as Map?)?.cast<String, Object?>() ?? const {};
    final parsedElements = rawElements.map(
      (k, v) => MapEntry(
        k,
        LabelElement.fromJson((v as Map).cast<String, Object?>()),
      ),
    );
    final rawOrder = (json['elementOrder'] as List?) ?? parsedElements.keys.toList();
    final rawDefaults = (json['defaultFieldValues'] as Map?) ?? const {};
    final rawCounters = (json['counterDefaults'] as Map?) ?? const {};
    final rawComputed = (json['computedFields'] as Map?) ?? const {};
    final rawHistoryFields = (json['historyVisibleFields'] as List?) ?? const [];
    return BaseTemplate(
      id: json['id'] as String,
      name: json['name'] as String,
      description: (json['description'] as String?) ?? '',
      defaultPrinterId: json['defaultPrinterId'] as String?,
      media: MediaSpec.fromJson((json['media'] as Map).cast<String, Object?>()),
      elements: parsedElements,
      elementOrder: rawOrder.map((e) => e.toString()).toList(growable: false),
      defaultFieldValues: rawDefaults.map(
        (k, v) => MapEntry(k.toString(), v.toString()),
      ),
      counterDefaults: rawCounters.map(
        (k, v) => MapEntry(
          k.toString(),
          CounterConfig.fromJson((v as Map).cast<String, Object?>()),
        ),
      ),
      computedFields: rawComputed.map(
        (k, v) => MapEntry(
          k.toString(),
          ComputedFieldDefinition.fromJson(
            (v as Map).cast<String, Object?>(),
          ),
        ),
      ),
      historyVisibleFields: rawHistoryFields
          .map((e) => e.toString())
          .where((e) => e.isNotEmpty)
          .toList(growable: false),
      version: (json['version'] as num?)?.toInt() ?? 1,
      createdAt: DateTime.parse(json['createdAt'] as String),
      updatedAt: DateTime.parse(json['updatedAt'] as String),
    );
  }
}

/// Product-specific variant inheriting layout from a [BaseTemplate] via sparse
/// property-level overrides.
class ProductVariant {
  ProductVariant({
    required this.id,
    required this.baseTemplateId,
    required this.sku,
    required this.name,
    required this.createdAt,
    required this.updatedAt,
    this.defaultPrinterIdOverride,
    Map<String, String> fieldValues = const {},
    Map<String, Map<String, Object?>> overrides = const {},
    Set<String> hiddenElementIds = const {},
    Map<String, LabelElement> addedElements = const {},
    List<String>? elementOrderOverride,
    this.version = 1,
  }) : fieldValues = Map<String, String>.unmodifiable(fieldValues),
       overrides = Map<String, Map<String, Object?>>.unmodifiable(
         overrides.map(
           (k, v) => MapEntry(k, Map<String, Object?>.unmodifiable(v)),
         ),
       ),
       hiddenElementIds = Set<String>.unmodifiable(hiddenElementIds),
       addedElements = Map<String, LabelElement>.unmodifiable(addedElements),
       elementOrderOverride = elementOrderOverride == null
           ? null
           : List<String>.unmodifiable(elementOrderOverride);

  final String id;
  final String baseTemplateId;
  final String sku;
  final String name;

  /// Optional printer override for this specific variant; falls back to
  /// `BaseTemplate.defaultPrinterId` when null.
  final String? defaultPrinterIdOverride;

  /// Product-specific placeholder values (`{{product_name}}`, `{{gtin}}`, etc.).
  final Map<String, String> fieldValues;

  /// Sparse property-level delta overrides keyed by `elementId -> propertyKey`.
  final Map<String, Map<String, Object?>> overrides;

  /// Base element IDs hidden specifically on this variant.
  final Set<String> hiddenElementIds;

  /// Extra elements present only on this variant.
  final Map<String, LabelElement> addedElements;

  /// Optional Z-order override (bottom-to-top element IDs) specific to this variant.
  final List<String>? elementOrderOverride;

  final int version;
  final DateTime createdAt;
  final DateTime updatedAt;

  /// Whether this variant has any layout/style deviations from its Base.
  bool get hasLayoutOverrides =>
      overrides.values.any((m) => m.isNotEmpty) ||
      hiddenElementIds.isNotEmpty ||
      addedElements.isNotEmpty ||
      elementOrderOverride != null;

  ProductVariant copyWith({
    String? sku,
    String? name,
    String? defaultPrinterIdOverride,
    bool clearDefaultPrinterOverride = false,
    Map<String, String>? fieldValues,
    Map<String, Map<String, Object?>>? overrides,
    Set<String>? hiddenElementIds,
    Map<String, LabelElement>? addedElements,
    List<String>? elementOrderOverride,
    bool clearElementOrderOverride = false,
    int? version,
    DateTime? updatedAt,
  }) {
    return ProductVariant(
      id: id,
      baseTemplateId: baseTemplateId,
      sku: sku ?? this.sku,
      name: name ?? this.name,
      defaultPrinterIdOverride: clearDefaultPrinterOverride
          ? null
          : (defaultPrinterIdOverride ?? this.defaultPrinterIdOverride),
      fieldValues: fieldValues ?? this.fieldValues,
      overrides: overrides ?? this.overrides,
      hiddenElementIds: hiddenElementIds ?? this.hiddenElementIds,
      addedElements: addedElements ?? this.addedElements,
      elementOrderOverride: clearElementOrderOverride
          ? null
          : (elementOrderOverride ?? this.elementOrderOverride),
      version: version ?? this.version,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, Object?> toJson() => {
    'id': id,
    'baseTemplateId': baseTemplateId,
    'sku': sku,
    'name': name,
    'defaultPrinterIdOverride': defaultPrinterIdOverride,
    'fieldValues': fieldValues,
    'overrides': overrides,
    'hiddenElementIds': hiddenElementIds.toList(growable: false),
    'addedElements': addedElements.map((k, v) => MapEntry(k, v.toJson())),
    'elementOrderOverride': elementOrderOverride,
    'version': version,
    'createdAt': createdAt.toUtc().toIso8601String(),
    'updatedAt': updatedAt.toUtc().toIso8601String(),
  };

  factory ProductVariant.fromJson(Map<String, Object?> json) {
    final rawFields = (json['fieldValues'] as Map?) ?? const {};
    final rawOverrides = (json['overrides'] as Map?) ?? const {};
    final parsedOverrides = <String, Map<String, Object?>>{};
    for (final entry in rawOverrides.entries) {
      final propMap = (entry.value as Map).cast<String, Object?>();
      parsedOverrides[entry.key.toString()] = propMap;
    }
    final rawHidden = (json['hiddenElementIds'] as List?) ?? const [];
    final rawAdded =
        (json['addedElements'] as Map?)?.cast<String, Object?>() ?? const {};
    final rawOrderOverride = json['elementOrderOverride'] as List?;
    return ProductVariant(
      id: json['id'] as String,
      baseTemplateId: json['baseTemplateId'] as String,
      sku: (json['sku'] as String?) ?? '',
      name: json['name'] as String,
      defaultPrinterIdOverride: json['defaultPrinterIdOverride'] as String?,
      fieldValues: rawFields.map(
        (k, v) => MapEntry(k.toString(), v.toString()),
      ),
      overrides: parsedOverrides,
      hiddenElementIds: rawHidden.map((e) => e.toString()).toSet(),
      addedElements: rawAdded.map(
        (k, v) => MapEntry(
          k,
          LabelElement.fromJson((v as Map).cast<String, Object?>()),
        ),
      ),
      elementOrderOverride: rawOrderOverride
          ?.map((e) => e.toString())
          .toList(growable: false),
      version: (json['version'] as num?)?.toInt() ?? 1,
      createdAt: DateTime.parse(json['createdAt'] as String),
      updatedAt: DateTime.parse(json['updatedAt'] as String),
    );
  }
}

/// Merged result of a [BaseTemplate] and optional [ProductVariant], carrying
/// exact override metadata for UI badges and "Reset to Base" / "Save to Base".
class EffectiveTemplate {
  EffectiveTemplate({
    required this.baseTemplate,
    required this.variant,
    required List<LabelElement> elements,
    required Map<String, Set<String>> overriddenProperties,
    required Set<String> addedElementIds,
    required this.effectivePrinterId,
  }) : elements = List<LabelElement>.unmodifiable(elements),
       overriddenProperties = Map<String, Set<String>>.unmodifiable(
         overriddenProperties.map(
           (k, v) => MapEntry(k, Set<String>.unmodifiable(v)),
         ),
       ),
       addedElementIds = Set<String>.unmodifiable(addedElementIds);

  final BaseTemplate baseTemplate;
  final ProductVariant? variant;
  final List<LabelElement> elements;

  /// Map of `elementId -> {propertyKeys}` currently overridden vs Base.
  final Map<String, Set<String>> overriddenProperties;

  /// Element IDs that exist only on the variant (not yet on Base).
  final Set<String> addedElementIds;

  /// Resolved default printer ID before any runtime print-screen override.
  final String? effectivePrinterId;

  /// Convenience check for rendering an "Overridden from Base" badge in UI.
  bool isPropertyOverridden(String elementId, String propertyKey) =>
      overriddenProperties[elementId]?.contains(propertyKey) ?? false;

  /// Convenience check whether any property of [elementId] differs from Base.
  bool isElementOverridden(String elementId) =>
      (overriddenProperties[elementId]?.isNotEmpty ?? false) ||
      addedElementIds.contains(elementId);
}
