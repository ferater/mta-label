/// Pure, immutable Base-to-Variant inheritance, override, reset, and promotion engine.
library;

import '../model/label_element.dart';
import '../model/template_models.dart';

/// Result of promoting variant changes back into a [BaseTemplate].
class PromotionResult {
  const PromotionResult({
    required this.updatedBase,
    required this.updatedVariant,
    required this.promotedElementIds,
    required this.promotedPropertyCount,
  });

  final BaseTemplate updatedBase;
  final ProductVariant updatedVariant;
  final Set<String> promotedElementIds;
  final int promotedPropertyCount;
}

/// Stateless domain service governing 2-level Base -> Variant inheritance.
class TemplateInheritanceResolver {
  const TemplateInheritanceResolver();

  /// Merges [base] with optional [variant] without mutating either object.
  EffectiveTemplate resolve(BaseTemplate base, [ProductVariant? variant]) {
    if (variant == null) {
      return EffectiveTemplate(
        baseTemplate: base,
        variant: null,
        elements: base.orderedElements,
        overriddenProperties: const {},
        addedElementIds: const {},
        effectivePrinterId: base.defaultPrinterId,
      );
    }

    if (variant.baseTemplateId != base.id) {
      throw ArgumentError(
        'Variant ${variant.id} references base ${variant.baseTemplateId}, '
        'expected ${base.id}',
      );
    }

    final resolvedById = <String, LabelElement>{};
    final overriddenProps = <String, Set<String>>{};

    for (final elementId in base.elementOrder) {
      final baseEl = base.elements[elementId];
      if (baseEl == null) continue;
      if (variant.hiddenElementIds.contains(elementId)) continue;

      final elementOverrides = variant.overrides[elementId];
      if (elementOverrides == null || elementOverrides.isEmpty) {
        resolvedById[elementId] = baseEl;
      } else {
        final effectiveEl = baseEl.applyPropertyOverrides(elementOverrides);
        resolvedById[elementId] = effectiveEl;
        overriddenProps[elementId] = elementOverrides.keys.toSet();
      }
    }

    for (final entry in variant.addedElements.entries) {
      resolvedById[entry.key] = entry.value;
    }

    final resolvedElements = <LabelElement>[];
    final seen = <String>{};
    if (variant.elementOrderOverride != null) {
      for (final id in variant.elementOrderOverride!) {
        final el = resolvedById[id];
        if (el != null && seen.add(id)) {
          resolvedElements.add(el);
        }
      }
    }
    for (final id in base.elementOrder) {
      final el = resolvedById[id];
      if (el != null && seen.add(id)) {
        resolvedElements.add(el);
      }
    }
    for (final id in variant.addedElements.keys) {
      final el = resolvedById[id];
      if (el != null && seen.add(id)) {
        resolvedElements.add(el);
      }
    }

    return EffectiveTemplate(
      baseTemplate: base,
      variant: variant,
      elements: resolvedElements,
      overriddenProperties: overriddenProps,
      addedElementIds: variant.addedElements.keys.toSet(),
      effectivePrinterId: resolveTargetPrinterId(base: base, variant: variant),
    );
  }

  /// Resolves final target printer priority:
  /// `runtimePrinterIdOverride` > `variant.defaultPrinterIdOverride` > `base.defaultPrinterId`.
  String? resolveTargetPrinterId({
    required BaseTemplate base,
    ProductVariant? variant,
    String? runtimePrinterIdOverride,
  }) {
    if (runtimePrinterIdOverride != null &&
        runtimePrinterIdOverride.isNotEmpty) {
      return runtimePrinterIdOverride;
    }
    if (variant?.defaultPrinterIdOverride != null &&
        variant!.defaultPrinterIdOverride!.isNotEmpty) {
      return variant.defaultPrinterIdOverride;
    }
    return base.defaultPrinterId;
  }

  /// Sets a single property override on [variant].
  ///
  /// Automatically prunes the override entry if [newValue] matches the value
  /// already on [base], keeping the override delta minimal and clean.
  ProductVariant setElementPropertyOverride({
    required BaseTemplate base,
    required ProductVariant variant,
    required String elementId,
    required String propertyKey,
    required Object? newValue,
    DateTime? now,
  }) {
    final timestamp = now ?? DateTime.now().toUtc();

    if (variant.addedElements.containsKey(elementId)) {
      final updatedAdded = Map<String, LabelElement>.from(variant.addedElements);
      updatedAdded[elementId] = updatedAdded[elementId]!.applyPropertyOverrides(
        {propertyKey: newValue},
      );
      return variant.copyWith(
        addedElements: updatedAdded,
        version: variant.version + 1,
        updatedAt: timestamp,
      );
    }

    final baseElement = base.elements[elementId];
    if (baseElement == null) {
      throw ArgumentError('Element $elementId not found in base ${base.id}');
    }

    final baseProps = baseElement.toPropertyMap();
    final nextOverrides = <String, Map<String, Object?>>{
      for (final e in variant.overrides.entries)
        e.key: Map<String, Object?>.from(e.value),
    };

    if (_valuesEqual(baseProps[propertyKey], newValue)) {
      nextOverrides[elementId]?.remove(propertyKey);
      if (nextOverrides[elementId]?.isEmpty ?? false) {
        nextOverrides.remove(elementId);
      }
    } else {
      nextOverrides.putIfAbsent(elementId, () => <String, Object?>{});
      nextOverrides[elementId]![propertyKey] = newValue;
    }

    return variant.copyWith(
      overrides: nextOverrides,
      version: variant.version + 1,
      updatedAt: timestamp,
    );
  }

  /// Resets a single overridden property back to the Base template's value.
  ProductVariant resetPropertyOverride({
    required ProductVariant variant,
    required String elementId,
    required String propertyKey,
    DateTime? now,
  }) {
    final existing = variant.overrides[elementId];
    if (existing == null || !existing.containsKey(propertyKey)) return variant;

    final nextOverrides = <String, Map<String, Object?>>{
      for (final e in variant.overrides.entries)
        e.key: Map<String, Object?>.from(e.value),
    };
    nextOverrides[elementId]!.remove(propertyKey);
    if (nextOverrides[elementId]!.isEmpty) {
      nextOverrides.remove(elementId);
    }

    return variant.copyWith(
      overrides: nextOverrides,
      version: variant.version + 1,
      updatedAt: now ?? DateTime.now().toUtc(),
    );
  }

  /// Resets all property overrides for [elementId] back to Base.
  ProductVariant resetElementOverrides({
    required ProductVariant variant,
    required String elementId,
    DateTime? now,
  }) {
    if (!variant.overrides.containsKey(elementId)) return variant;
    final nextOverrides = Map<String, Map<String, Object?>>.from(
      variant.overrides,
    )..remove(elementId);
    return variant.copyWith(
      overrides: nextOverrides,
      version: variant.version + 1,
      updatedAt: now ?? DateTime.now().toUtc(),
    );
  }

  /// Promotes either a single [propertyKey] or all overrides of [elementId]
  /// (including a variant-added element) from [variant] back into [base].
  PromotionResult promoteSelectedToBase({
    required BaseTemplate base,
    required ProductVariant variant,
    required String elementId,
    String? propertyKey,
    DateTime? now,
  }) {
    final timestamp = now ?? DateTime.now().toUtc();
    final nextBaseElements = Map<String, LabelElement>.from(base.elements);
    final nextBaseOrder = List<String>.from(base.elementOrder);
    final nextOverrides = <String, Map<String, Object?>>{
      for (final e in variant.overrides.entries)
        e.key: Map<String, Object?>.from(e.value),
    };
    final nextAdded = Map<String, LabelElement>.from(variant.addedElements);
    var promotedCount = 0;

    if (nextAdded.containsKey(elementId)) {
      final added = nextAdded.remove(elementId)!;
      nextBaseElements[elementId] = added;
      if (!nextBaseOrder.contains(elementId)) {
        nextBaseOrder.add(elementId);
      }
      promotedCount = 1;
    } else {
      final baseEl = nextBaseElements[elementId];
      final elOverrides = nextOverrides[elementId];
      if (baseEl != null && elOverrides != null && elOverrides.isNotEmpty) {
        if (propertyKey != null) {
          if (elOverrides.containsKey(propertyKey)) {
            final value = elOverrides.remove(propertyKey);
            nextBaseElements[elementId] = baseEl.applyPropertyOverrides({
              propertyKey: value,
            });
            promotedCount = 1;
          }
        } else {
          nextBaseElements[elementId] = baseEl.applyPropertyOverrides(
            elOverrides,
          );
          promotedCount = elOverrides.length;
          elOverrides.clear();
        }
        if (elOverrides.isEmpty) {
          nextOverrides.remove(elementId);
        }
      }
    }

    if (promotedCount == 0) {
      return PromotionResult(
        updatedBase: base,
        updatedVariant: variant,
        promotedElementIds: const {},
        promotedPropertyCount: 0,
      );
    }

    return PromotionResult(
      updatedBase: base.copyWith(
        elements: nextBaseElements,
        elementOrder: nextBaseOrder,
        version: base.version + 1,
        updatedAt: timestamp,
      ),
      updatedVariant: variant.copyWith(
        overrides: nextOverrides,
        addedElements: nextAdded,
        version: variant.version + 1,
        updatedAt: timestamp,
      ),
      promotedElementIds: {elementId},
      promotedPropertyCount: promotedCount,
    );
  }

  /// Promotes ALL layout overrides, added elements, and hidden states from
  /// [variant] back to [base], cleaning the variant's override maps.
  PromotionResult promoteAllToBase({
    required BaseTemplate base,
    required ProductVariant variant,
    DateTime? now,
  }) {
    final timestamp = now ?? DateTime.now().toUtc();
    final nextBaseElements = Map<String, LabelElement>.from(base.elements);
    final nextBaseOrder = List<String>.from(base.elementOrder);
    final promotedIds = <String>{};
    var promotedCount = 0;

    for (final entry in variant.overrides.entries) {
      final baseEl = nextBaseElements[entry.key];
      if (baseEl != null && entry.value.isNotEmpty) {
        nextBaseElements[entry.key] = baseEl.applyPropertyOverrides(entry.value);
        promotedIds.add(entry.key);
        promotedCount += entry.value.length;
      }
    }

    for (final entry in variant.addedElements.entries) {
      nextBaseElements[entry.key] = entry.value;
      if (!nextBaseOrder.contains(entry.key)) {
        nextBaseOrder.add(entry.key);
      }
      promotedIds.add(entry.key);
      promotedCount += 1;
    }

    for (final hiddenId in variant.hiddenElementIds) {
      final baseEl = nextBaseElements[hiddenId];
      if (baseEl != null) {
        nextBaseElements[hiddenId] = baseEl.applyPropertyOverrides({
          ElementPropertyKeys.visible: false,
        });
        promotedIds.add(hiddenId);
        promotedCount += 1;
      }
    }

    if (variant.elementOrderOverride != null) {
      final reordered = <String>[];
      final seen = <String>{};
      for (final id in variant.elementOrderOverride!) {
        if (nextBaseElements.containsKey(id) && seen.add(id)) {
          reordered.add(id);
        }
      }
      for (final id in nextBaseOrder) {
        if (nextBaseElements.containsKey(id) && seen.add(id)) {
          reordered.add(id);
        }
      }
      if (reordered.length == nextBaseOrder.length) {
        var orderChanged = false;
        for (var i = 0; i < reordered.length; i++) {
          if (reordered[i] != nextBaseOrder[i]) {
            orderChanged = true;
            break;
          }
        }
        if (orderChanged) {
          nextBaseOrder
            ..clear()
            ..addAll(reordered);
          promotedCount += 1;
        }
      }
    }

    if (promotedCount == 0) {
      return PromotionResult(
        updatedBase: base,
        updatedVariant: variant,
        promotedElementIds: const {},
        promotedPropertyCount: 0,
      );
    }

    return PromotionResult(
      updatedBase: base.copyWith(
        elements: nextBaseElements,
        elementOrder: nextBaseOrder,
        version: base.version + 1,
        updatedAt: timestamp,
      ),
      updatedVariant: variant.copyWith(
        overrides: const {},
        hiddenElementIds: const {},
        addedElements: const {},
        clearElementOrderOverride: true,
        version: variant.version + 1,
        updatedAt: timestamp,
      ),
      promotedElementIds: promotedIds,
      promotedPropertyCount: promotedCount,
    );
  }

  /// Removes redundant overrides from a sibling variant when its overridden
  /// value now equals the updated [base] value.
  ProductVariant pruneRedundantOverrides({
    required BaseTemplate base,
    required ProductVariant sibling,
    DateTime? now,
  }) {
    var changed = false;
    final nextOverrides = <String, Map<String, Object?>>{};
    for (final entry in sibling.overrides.entries) {
      final baseEl = base.elements[entry.key];
      if (baseEl == null) continue;
      final baseProps = baseEl.toPropertyMap();
      final kept = <String, Object?>{};
      for (final prop in entry.value.entries) {
        if (_valuesEqual(baseProps[prop.key], prop.value)) {
          changed = true;
        } else {
          kept[prop.key] = prop.value;
        }
      }
      if (kept.isNotEmpty) {
        nextOverrides[entry.key] = kept;
      } else if (entry.value.isNotEmpty) {
        changed = true;
      }
    }
    if (!changed) return sibling;
    return sibling.copyWith(
      overrides: nextOverrides,
      version: sibling.version + 1,
      updatedAt: now ?? DateTime.now().toUtc(),
    );
  }
}

bool _valuesEqual(Object? a, Object? b) {
  if (a == b) return true;
  if (a is List && b is List) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (!_valuesEqual(a[i], b[i])) return false;
    }
    return true;
  }
  return false;
}
