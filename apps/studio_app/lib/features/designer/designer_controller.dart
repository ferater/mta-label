/// Riverpod Designer Controller with Command Pattern Undo/Redo, multi-select,
/// alignment, Z-order layers, lock/hide, and Base/Variant inheritance controls.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mta_label_domain/mta_label_domain.dart';

import '../../app/providers.dart';
import '../../core/clipboard/internal_clipboard.dart';
import 'canvas_geometry.dart';
import 'command_history.dart';

/// Layer entry displayed in the left Layers panel (includes hidden Base elements
/// so users can easily toggle them back to visible).
class DesignerLayerEntry {
  const DesignerLayerEntry({
    required this.element,
    required this.isHiddenOnVariant,
    required this.isOverridden,
    required this.isAddedOnVariant,
    required this.canReorder,
  });

  final LabelElement element;
  final bool isHiddenOnVariant;
  final bool isOverridden;
  final bool isAddedOnVariant;
  final bool canReorder;

  bool get isEffectivelyVisible => element.visible && !isHiddenOnVariant;
}

class DesignerState {
  DesignerState({
    required this.baseTemplate,
    required this.activeVariant,
    required this.effective,
    List<String> selectedElementOrder = const [],
    this.zoom = 1.0,
    this.panOffset = Offset.zero,
    this.snapGridUm = 1000,
    this.showRulers = true,
    this.isDirty = false,
  }) : selectedElementOrder = List<String>.unmodifiable(selectedElementOrder),
       selectedElementIds = Set<String>.unmodifiable(selectedElementOrder);

  final BaseTemplate baseTemplate;
  final ProductVariant? activeVariant;
  final EffectiveTemplate effective;

  /// Ordered selection history; the LAST item is the fixed alignment anchor.
  final List<String> selectedElementOrder;
  final Set<String> selectedElementIds;
  final double zoom;
  final Offset panOffset;
  final int snapGridUm;
  final bool showRulers;
  final bool isDirty;

  bool get isEditingVariant => activeVariant != null;

  /// Fixed key-object anchor (last-selected element) for multi-element alignment.
  String? get anchorElementId =>
      selectedElementOrder.isNotEmpty ? selectedElementOrder.last : null;

  /// Returns the selected ID when exactly one element is selected, else null.
  String? get selectedElementId =>
      selectedElementOrder.length == 1 ? selectedElementOrder.first : null;

  /// Returns the lone selected element when exactly one is selected, else null.
  LabelElement? get selectedElement {
    final id = selectedElementId;
    if (id == null) return null;
    for (final el in effective.elements) {
      if (el.id == id) return el;
    }
    return null;
  }

  /// All currently selected elements in draw order.
  List<LabelElement> get selectedElements => [
    for (final el in effective.elements)
      if (selectedElementIds.contains(el.id)) el,
  ];

  /// Complete ordered layer list (topmost layer first for familiar studio UX).
  List<DesignerLayerEntry> get layersTopFirst {
    final variant = activeVariant;
    final effectiveById = {for (final e in effective.elements) e.id: e};
    final entryById = <String, DesignerLayerEntry>{};

    for (final id in baseTemplate.elementOrder) {
      final baseEl = baseTemplate.elements[id];
      if (baseEl == null) continue;
      final hiddenOnVar = variant?.hiddenElementIds.contains(id) ?? false;
      final displayEl = effectiveById[id] ?? baseEl;
      entryById[id] = DesignerLayerEntry(
        element: displayEl,
        isHiddenOnVariant: hiddenOnVar,
        isOverridden: effective.isElementOverridden(id) || hiddenOnVar,
        isAddedOnVariant: false,
        canReorder: true,
      );
    }

    if (variant != null) {
      for (final entry in variant.addedElements.entries) {
        entryById[entry.key] = DesignerLayerEntry(
          element: entry.value,
          isHiddenOnVariant: false,
          isOverridden: true,
          isAddedOnVariant: true,
          canReorder: true,
        );
      }
    }

    final orderedBottomFirst = <DesignerLayerEntry>[];
    final seen = <String>{};
    if (variant?.elementOrderOverride != null) {
      for (final id in variant!.elementOrderOverride!) {
        final item = entryById[id];
        if (item != null && seen.add(id)) {
          orderedBottomFirst.add(item);
        }
      }
    }
    for (final id in baseTemplate.elementOrder) {
      final item = entryById[id];
      if (item != null && seen.add(id)) {
        orderedBottomFirst.add(item);
      }
    }
    if (variant != null) {
      for (final id in variant.addedElements.keys) {
        final item = entryById[id];
        if (item != null && seen.add(id)) {
          orderedBottomFirst.add(item);
        }
      }
    }

    return orderedBottomFirst.reversed.toList(growable: false);
  }

  DesignerState copyWith({
    BaseTemplate? baseTemplate,
    ProductVariant? activeVariant,
    bool clearActiveVariant = false,
    EffectiveTemplate? effective,
    List<String>? selectedElementOrder,
    double? zoom,
    Offset? panOffset,
    int? snapGridUm,
    bool? showRulers,
    bool? isDirty,
  }) {
    return DesignerState(
      baseTemplate: baseTemplate ?? this.baseTemplate,
      activeVariant: clearActiveVariant
          ? null
          : (activeVariant ?? this.activeVariant),
      effective: effective ?? this.effective,
      selectedElementOrder: selectedElementOrder ?? this.selectedElementOrder,
      zoom: zoom ?? this.zoom,
      panOffset: panOffset ?? this.panOffset,
      snapGridUm: snapGridUm ?? this.snapGridUm,
      showRulers: showRulers ?? this.showRulers,
      isDirty: isDirty ?? this.isDirty,
    );
  }
}

class _Snapshot {
  const _Snapshot(this.base, this.variant);
  final BaseTemplate base;
  final ProductVariant? variant;
}

class DesignerController extends StateNotifier<DesignerState> {
  DesignerController(this._ref) : super(_buildInitial(_ref)) {
    _ref.listen<WorkspaceDataState>(workspaceProvider, (prev, next) {
      _syncWithServerTemplates(next);
    });
  }

  final Ref _ref;
  static const _resolver = TemplateInheritanceResolver();
  final EditorHistoryStack<_Snapshot> _history = EditorHistoryStack<_Snapshot>();
  int _elementSeq = 100;

  bool get canUndo => _history.canUndo;
  bool get canRedo => _history.canRedo;
  String? get undoLabel => _history.undoLabel;
  String? get redoLabel => _history.redoLabel;

  void _syncWithServerTemplates(WorkspaceDataState ws) {
    if (ws.baseTemplates.isEmpty) return;
    if (state.isDirty || _history.canUndo) return;

    final currentInServer = ws.baseTemplates
        .where((b) => b.id == state.baseTemplate.id)
        .firstOrNull;
    if (currentInServer == null) {
      // Initial hardcoded seed was replaced by real SQLite templates from server!
      openDocument(base: ws.baseTemplates.first);
      return;
    }

    final freshVariant = state.activeVariant == null
        ? null
        : ws.variants
              .where((v) => v.id == state.activeVariant!.id)
              .firstOrNull;

    final baseChanged =
        currentInServer.version != state.baseTemplate.version ||
        currentInServer.updatedAt.isAfter(state.baseTemplate.updatedAt);
    final variantChanged =
        (state.activeVariant != null && freshVariant == null) ||
        (freshVariant != null &&
            state.activeVariant != null &&
            (freshVariant.version != state.activeVariant!.version ||
                freshVariant.updatedAt.isAfter(state.activeVariant!.updatedAt)));

    if (baseChanged || variantChanged) {
      openDocument(
        base: currentInServer,
        variant: freshVariant,
      );
    }
  }

  static DesignerState _buildInitial(Ref ref) {
    final ws = ref.read(workspaceProvider);
    final base = ws.baseTemplates.first;
    final effective = _resolver.resolve(base);
    return DesignerState(
      baseTemplate: base,
      activeVariant: null,
      effective: effective,
      selectedElementOrder: effective.elements.isNotEmpty
          ? [effective.elements.first.id]
          : const [],
    );
  }

  void openDocument({
    required BaseTemplate base,
    ProductVariant? variant,
  }) {
    _history.clear();
    final effective = _resolver.resolve(base, variant);
    state = state.copyWith(
      baseTemplate: base,
      activeVariant: variant,
      clearActiveVariant: variant == null,
      effective: effective,
      selectedElementOrder: const [],
      isDirty: false,
    );
  }

  /// Selects a single element (or toggles membership when [additive] is true).
  /// Newly added items append to the end so the LAST selected is the fixed anchor.
  void selectElement(String? elementId, {bool additive = false}) {
    if (elementId == null) {
      if (!additive) {
        state = state.copyWith(selectedElementOrder: const []);
      }
      return;
    }
    if (!additive) {
      state = state.copyWith(selectedElementOrder: [elementId]);
      return;
    }
    final next = List<String>.from(state.selectedElementOrder);
    if (next.contains(elementId)) {
      next.remove(elementId);
    } else {
      next.add(elementId);
    }
    state = state.copyWith(selectedElementOrder: next);
  }

  /// Replaces current selection with [ids] (preserves iteration order).
  void selectElements(Iterable<String> ids) {
    final seen = <String>{};
    final ordered = <String>[
      for (final id in ids)
        if (seen.add(id)) id,
    ];
    state = state.copyWith(selectedElementOrder: ordered);
  }

  /// Selects all currently visible elements on the canvas (`Ctrl+A`).
  void selectAllVisible() {
    final ids = {
      for (final el in state.effective.elements)
        if (el.visible) el.id,
    };
    selectElements(ids);
  }

  /// Nudges all selected unlocked elements by `(dxUm, dyUm)` in ONE Command.
  void nudgeSelected(int dxUm, int dyUm) {
    final updates = <String, ElementBounds>{};
    for (final el in state.selectedElements) {
      if (el.locked) continue;
      updates[el.id] = ElementBounds.fromElement(el).translate(dxUm, dyUm);
    }
    if (updates.isEmpty) return;
    commitMultiBounds(updates, description: 'Ögeyi kaydır');
  }

  /// Duplicates all selected elements (+3mm offset) in ONE Command (`Ctrl+D`).
  void duplicateSelected({int offsetUm = 3000}) {
    final selected = state.selectedElements;
    if (selected.isEmpty) return;
    final prev = _Snapshot(state.baseTemplate, state.activeVariant);
    final now = DateTime.now().toUtc();
    final newIds = <String>{};
    final usedNames = <String>{
      for (final l in state.layersTopFirst) l.element.name,
    };

    if (state.activeVariant == null) {
      final nextElements = Map<String, LabelElement>.from(
        state.baseTemplate.elements,
      );
      final nextOrder = List<String>.from(state.baseTemplate.elementOrder);
      for (final src in selected) {
        final newId = nextElementId(src.typeId);
        final nextName = nextCopyLayerName(src.name, usedNames);
        usedNames.add(nextName);
        final map = src.toJson()
          ..['id'] = newId
          ..['xUm'] = src.xUm + offsetUm
          ..['yUm'] = src.yUm + offsetUm
          ..['name'] = nextName;
        nextElements[newId] = LabelElement.fromJson(map);
        nextOrder.add(newId);
        newIds.add(newId);
      }
      _commit(
        selected.length == 1 ? 'Ögeyi çoğalt' : '${selected.length} ögeyi çoğalt',
        prev,
        _Snapshot(
          state.baseTemplate.copyWith(
            elements: nextElements,
            elementOrder: nextOrder,
            updatedAt: now,
          ),
          null,
        ),
      );
    } else {
      final v = state.activeVariant!;
      final nextAdded = Map<String, LabelElement>.from(v.addedElements);
      for (final src in selected) {
        final newId = nextElementId(src.typeId);
        final nextName = nextCopyLayerName(src.name, usedNames);
        usedNames.add(nextName);
        final map = src.toJson()
          ..['id'] = newId
          ..['xUm'] = src.xUm + offsetUm
          ..['yUm'] = src.yUm + offsetUm
          ..['name'] = nextName;
        nextAdded[newId] = LabelElement.fromJson(map);
        newIds.add(newId);
      }
      _commit(
        'Etikette çoğalt',
        prev,
        _Snapshot(
          state.baseTemplate,
          v.copyWith(addedElements: nextAdded, updatedAt: now),
        ),
      );
    }
    selectElements(newIds);
  }

  /// Renames layer [elementId] to [newName] (coalesced for live Inspector typing).
  void renameElement(
    String elementId,
    String newName, {
    String? coalesceKey,
  }) {
    final trimmed = newName.trim();
    if (trimmed.isEmpty) return;
    updateElementProperties(
      elementId,
      {ElementPropertyKeys.name: trimmed},
      description: 'Katmanı yeniden adlandır',
      coalesceKey: coalesceKey,
    );
  }

  void setZoom(double nextZoom) {
    state = state.copyWith(zoom: nextZoom.clamp(0.25, 8.0));
  }

  void setPanOffset(Offset offset) {
    state = state.copyWith(panOffset: offset);
  }

  /// Resets viewport to optimally fit and center the current label inside [viewportSize].
  void fitToViewport(Size viewportSize) {
    if (viewportSize.width <= 0 || viewportSize.height <= 0) {
      resetViewport();
      return;
    }
    final media = state.baseTemplate.media;
    final fit = computeFitToViewport(
      viewportWidthPx: viewportSize.width,
      viewportHeightPx: viewportSize.height,
      labelWidthUm: media.widthUm,
      labelHeightUm: media.heightUm,
    );
    state = state.copyWith(
      zoom: fit.zoom,
      panOffset: Offset(fit.panOffsetX, fit.panOffsetY),
    );
  }

  void resetViewport() {
    state = state.copyWith(zoom: 1.0, panOffset: Offset.zero);
  }

  void setSnapGridUm(int um) {
    state = state.copyWith(snapGridUm: um);
  }

  void updateMediaSpec(MediaSpec nextMedia, {String? coalesceKey}) {
    final prev = _Snapshot(state.baseTemplate, state.activeVariant);
    final nextBase = state.baseTemplate.copyWith(
      media: nextMedia,
      updatedAt: DateTime.now().toUtc(),
    );
    _commit(
      'Etiket boyutunu değiştir',
      prev,
      _Snapshot(nextBase, state.activeVariant),
      coalesceKey: coalesceKey,
    );
  }

  /// Assigns or clears the default printer for the active [BaseTemplate].
  void updateBaseDefaultPrinter(String? printerId) {
    final current = state.baseTemplate.defaultPrinterId;
    if (current == printerId) return;
    final prev = _Snapshot(state.baseTemplate, state.activeVariant);
    final nextBase = state.baseTemplate.copyWith(
      defaultPrinterId: printerId,
      clearDefaultPrinter: printerId == null,
      updatedAt: DateTime.now().toUtc(),
    );
    _commit(
      'Base varsayılan yazıcıyı değiştir',
      prev,
      _Snapshot(nextBase, state.activeVariant),
    );
  }

  /// Updates or creates the [CounterConfig] defaults (startValue, step, padWidth,
  /// prefix, suffix) for [counterKey] on the active [BaseTemplate].
  void updateCounterConfig(String counterKey, CounterConfig config) {
    final trimmedKey = counterKey.trim();
    if (trimmedKey.isEmpty) return;
    final current = state.baseTemplate.counterDefaults[trimmedKey];
    if (current == config) return;

    final prev = _Snapshot(state.baseTemplate, state.activeVariant);
    final nextCounters = Map<String, CounterConfig>.from(
      state.baseTemplate.counterDefaults,
    )..[trimmedKey] = config;
    final nextBase = state.baseTemplate.copyWith(
      counterDefaults: nextCounters,
      updatedAt: DateTime.now().toUtc(),
    );
    _commit(
      'Sayaç ayarı: $trimmedKey',
      prev,
      _Snapshot(nextBase, state.activeVariant),
      coalesceKey: 'counter:$trimmedKey',
    );
  }

  /// Creates or updates a named visual [ComputedFieldDefinition] on the active
  /// [BaseTemplate] (and optionally seeds sample default values for any brand-new
  /// source variables so the live canvas preview displays realistic output).
  void upsertComputedField(
    ComputedFieldDefinition field, {
    String? previousKey,
    Map<String, String> seedDefaults = const {},
    bool autoAddLayer = false,
  }) {
    final trimmedKey = field.key.trim();
    if (trimmedKey.isEmpty) return;

    final prev = _Snapshot(state.baseTemplate, state.activeVariant);
    final now = DateTime.now().toUtc();
    final nextComputed = Map<String, ComputedFieldDefinition>.from(
      state.baseTemplate.computedFields,
    );
    if (previousKey != null && previousKey != trimmedKey) {
      nextComputed.remove(previousKey);
    }
    final normalizedField = field.copyWith(key: trimmedKey);
    nextComputed[trimmedKey] = normalizedField;

    final nextDefaults = Map<String, String>.from(
      state.baseTemplate.defaultFieldValues,
    );
    for (final entry in seedDefaults.entries) {
      if ((nextDefaults[entry.key] ?? '').isEmpty && entry.value.isNotEmpty) {
        nextDefaults[entry.key] = entry.value;
      }
    }

    var nextBase = state.baseTemplate.copyWith(
      computedFields: nextComputed,
      defaultFieldValues: nextDefaults,
      updatedAt: now,
    );
    var nextVariant = state.activeVariant;
    String? createdLayerId;

    if (autoAddLayer) {
      final newEl = _buildComputedTextElement(normalizedField);
      createdLayerId = newEl.id;
      if (nextVariant == null) {
        final nextElements = Map<String, LabelElement>.from(nextBase.elements)
          ..[newEl.id] = newEl;
        final nextOrder = [...nextBase.elementOrder, newEl.id];
        nextBase = nextBase.copyWith(
          elements: nextElements,
          elementOrder: nextOrder,
        );
      } else {
        final nextAdded = Map<String, LabelElement>.from(
          nextVariant.addedElements,
        )..[newEl.id] = newEl;
        nextVariant = nextVariant.copyWith(
          addedElements: nextAdded,
          updatedAt: now,
        );
      }
    }

    _commit(
      'Hesaplanan alan: $trimmedKey',
      prev,
      _Snapshot(nextBase, nextVariant),
    );
    if (createdLayerId != null) {
      selectElement(createdLayerId);
    }
  }

  /// Places an existing [ComputedFieldDefinition] onto the canvas as a new
  /// `TextElement` layer in the first available empty area and selects it.
  void addComputedFieldToCanvas(ComputedFieldDefinition field) {
    final el = _buildComputedTextElement(field);
    addElement(el);
  }

  /// Moves an existing layer [elementId] to `(xUm, yUm)` when dropped from the
  /// Layers list onto the canvas (automatically unhiding it if hidden).
  void moveLayerToCanvasPoint(
    String elementId, {
    required int xUm,
    required int yUm,
  }) {
    final layer = state.layersTopFirst
        .where((l) => l.element.id == elementId)
        .firstOrNull;
    if (layer == null) return;
    final el = layer.element;
    if (el.locked) return;

    final maxX = state.baseTemplate.media.widthUm - el.widthUm;
    final maxY = state.baseTemplate.media.heightUm - el.heightUm;
    final clampedX = maxX > 0 ? xUm.clamp(0, maxX).toInt() : 0;
    final clampedY = maxY > 0 ? yUm.clamp(0, maxY).toInt() : 0;

    final prev = _Snapshot(state.baseTemplate, state.activeVariant);
    final now = DateTime.now().toUtc();

    if (state.activeVariant == null) {
      final current = state.baseTemplate.elements[elementId];
      if (current == null) return;
      final updated = current.applyPropertyOverrides({
        ElementPropertyKeys.xUm: clampedX,
        ElementPropertyKeys.yUm: clampedY,
        ElementPropertyKeys.visible: true,
      });
      final nextElements = Map<String, LabelElement>.from(
        state.baseTemplate.elements,
      )..[elementId] = updated;
      _commit(
        'Katmanı tuvale yerleştir: ${el.name}',
        prev,
        _Snapshot(
          state.baseTemplate.copyWith(elements: nextElements, updatedAt: now),
          null,
        ),
      );
    } else {
      var nextVar = state.activeVariant!;
      if (nextVar.hiddenElementIds.contains(elementId)) {
        final nextHidden = Set<String>.from(nextVar.hiddenElementIds)
          ..remove(elementId);
        nextVar = nextVar.copyWith(hiddenElementIds: nextHidden, updatedAt: now);
      }
      nextVar = _resolver.setElementPropertyOverride(
        base: state.baseTemplate,
        variant: nextVar,
        elementId: elementId,
        propertyKey: ElementPropertyKeys.xUm,
        newValue: clampedX,
        now: now,
      );
      nextVar = _resolver.setElementPropertyOverride(
        base: state.baseTemplate,
        variant: nextVar,
        elementId: elementId,
        propertyKey: ElementPropertyKeys.yUm,
        newValue: clampedY,
        now: now,
      );
      _commit(
        'Katmanı tuvale yerleştir: ${el.name}',
        prev,
        _Snapshot(state.baseTemplate, nextVar),
      );
    }
    selectElement(elementId);
  }

  TextElement _buildComputedTextElement(ComputedFieldDefinition field) {
    const itemW = 40000;
    const itemH = 8000;
    final pos = findEmptyPlacement(
      media: state.baseTemplate.media,
      existingElements: state.effective.elements,
      itemWidthUm: itemW,
      itemHeightUm: itemH,
      snapGridUm: state.snapGridUm,
    );
    return TextElement(
      id: nextElementId('cf'),
      name: field.label.trim().isNotEmpty ? field.label.trim() : field.key,
      xUm: pos.xUm,
      yUm: pos.yUm,
      widthUm: itemW,
      heightUm: itemH,
      text: '{{${field.key}}}',
      fontSizePt: 11,
    );
  }

  /// Removes a [ComputedFieldDefinition] from the active [BaseTemplate].
  void removeComputedField(String key) {
    if (!state.baseTemplate.computedFields.containsKey(key)) return;
    final prev = _Snapshot(state.baseTemplate, state.activeVariant);
    final nextComputed = Map<String, ComputedFieldDefinition>.from(
      state.baseTemplate.computedFields,
    )..remove(key);
    final nextBase = state.baseTemplate.copyWith(
      computedFields: nextComputed,
      updatedAt: DateTime.now().toUtc(),
    );
    _commit(
      'Hesaplanan alanı sil: $key',
      prev,
      _Snapshot(nextBase, state.activeVariant),
    );
  }

  /// Sets or clears a default variable value on the active [BaseTemplate].
  /// Used whenever a variant or runtime print request omits [key].
  void updateDefaultFieldValue(String key, String value) {
    final trimmedKey = key.trim();
    if (trimmedKey.isEmpty) return;
    final current = state.baseTemplate.defaultFieldValues[trimmedKey] ?? '';
    if (current == value) return;

    final prev = _Snapshot(state.baseTemplate, state.activeVariant);
    final nextDefaults = Map<String, String>.from(
      state.baseTemplate.defaultFieldValues,
    );
    if (value.isEmpty) {
      nextDefaults.remove(trimmedKey);
    } else {
      nextDefaults[trimmedKey] = value;
    }
    final nextBase = state.baseTemplate.copyWith(
      defaultFieldValues: nextDefaults,
      updatedAt: DateTime.now().toUtc(),
    );
    _commit(
      'Öntanımlı değer: $trimmedKey',
      prev,
      _Snapshot(nextBase, state.activeVariant),
      coalesceKey: 'base_default:$trimmedKey',
    );
  }

  /// Sets or clears a variable value on the active [ProductVariant] (when editing a variant).
  void updateVariantFieldValue(String key, String value) {
    final v = state.activeVariant;
    final trimmedKey = key.trim();
    if (v == null || trimmedKey.isEmpty) return;
    final current = v.fieldValues[trimmedKey] ?? '';
    if (current == value) return;

    final prev = _Snapshot(state.baseTemplate, v);
    final nextFields = Map<String, String>.from(v.fieldValues);
    if (value.isEmpty) {
      nextFields.remove(trimmedKey);
    } else {
      nextFields[trimmedKey] = value;
    }
    final nextVar = v.copyWith(
      sku: trimmedKey == 'sku' ? value.trim() : v.sku,
      fieldValues: nextFields,
      updatedAt: DateTime.now().toUtc(),
    );
    _commit(
      'Etiket değeri: $trimmedKey',
      prev,
      _Snapshot(state.baseTemplate, nextVar),
      coalesceKey: 'variant_field:${v.id}:$trimmedKey',
    );
  }

  /// Updates SKU, Name, or optional default printer override on the active Product.
  void updateVariantMetadata({
    String? sku,
    String? name,
    String? defaultPrinterIdOverride,
    bool clearPrinterOverride = false,
  }) {
    final v = state.activeVariant;
    if (v == null) return;
    final nextSku = sku ?? v.sku;
    final nextName = name ?? v.name;
    final nextPrinter = clearPrinterOverride
        ? null
        : (defaultPrinterIdOverride ?? v.defaultPrinterIdOverride);
    if (nextSku == v.sku &&
        nextName == v.name &&
        nextPrinter == v.defaultPrinterIdOverride) {
      return;
    }

    final prev = _Snapshot(state.baseTemplate, v);
    final nextVar = v.copyWith(
      sku: nextSku,
      name: nextName,
      defaultPrinterIdOverride: nextPrinter,
      clearDefaultPrinterOverride: clearPrinterOverride,
      updatedAt: DateTime.now().toUtc(),
    );
    _commit(
      'Etiket bilgilerini güncelle',
      prev,
      _Snapshot(state.baseTemplate, nextVar),
      coalesceKey: 'variant_meta:${v.id}',
    );
  }

  /// Updates which fields from this Base template are pinned to appear in
  /// Print History summary badges and per-template dynamic columns.
  void updateHistoryVisibleFields(List<String> fields) {
    final cleaned = <String>[];
    for (final raw in fields) {
      final k = raw.trim();
      if (k.isNotEmpty && !cleaned.contains(k)) {
        cleaned.add(k);
      }
    }
    final prev = _Snapshot(state.baseTemplate, state.activeVariant);
    final nextBase = state.baseTemplate.copyWith(
      historyVisibleFields: cleaned,
      updatedAt: DateTime.now().toUtc(),
    );
    _commit(
      'Geçmiş tablosu alanlarını güncelle',
      prev,
      _Snapshot(nextBase, state.activeVariant),
    );
  }

  /// Resets ALL layout overrides, hidden items, and added elements on the active
  /// Product so it inherits the Base Template layout 100% cleanly again.
  void resetAllVariantLayoutOverrides() {
    final v = state.activeVariant;
    if (v == null || !v.hasLayoutOverrides) return;
    final prev = _Snapshot(state.baseTemplate, v);
    final nextVar = v.copyWith(
      overrides: const {},
      hiddenElementIds: const {},
      addedElements: const {},
      clearElementOrderOverride: true,
      updatedAt: DateTime.now().toUtc(),
    );
    _commit(
      "Tüm yerleşimi Base'e sıfırla",
      prev,
      _Snapshot(state.baseTemplate, nextVar),
    );
  }

  void addElement(LabelElement element) {
    final prev = _Snapshot(state.baseTemplate, state.activeVariant);
    if (state.activeVariant == null) {
      final nextElements = Map<String, LabelElement>.from(
        state.baseTemplate.elements,
      )..[element.id] = element;
      final nextOrder = [...state.baseTemplate.elementOrder, element.id];
      final nextBase = state.baseTemplate.copyWith(
        elements: nextElements,
        elementOrder: nextOrder,
        updatedAt: DateTime.now().toUtc(),
      );
      _commit('Öge ekle: ${element.name}', prev, _Snapshot(nextBase, null));
    } else {
      final v = state.activeVariant!;
      final nextAdded = Map<String, LabelElement>.from(v.addedElements)
        ..[element.id] = element;
      final nextVar = v.copyWith(
        addedElements: nextAdded,
        updatedAt: DateTime.now().toUtc(),
      );
      _commit(
        'Varyasyona öge ekle: ${element.name}',
        prev,
        _Snapshot(state.baseTemplate, nextVar),
      );
    }
    selectElement(element.id);
  }

  String nextElementId(String prefix) =>
      '${prefix}_${DateTime.now().millisecondsSinceEpoch}_${++_elementSeq}';

  /// Deletes (on Base) or hides/removes (on Variant) all selected elements in
  /// one reversible Command.
  void deleteSelectedElements() {
    final ids = state.selectedElementIds;
    if (ids.isEmpty) return;
    final prev = _Snapshot(state.baseTemplate, state.activeVariant);
    final now = DateTime.now().toUtc();

    if (state.activeVariant == null) {
      final nextElements = Map<String, LabelElement>.from(
        state.baseTemplate.elements,
      )..removeWhere((k, _) => ids.contains(k));
      final nextOrder = state.baseTemplate.elementOrder
          .where((id) => !ids.contains(id))
          .toList(growable: false);
      final nextBase = state.baseTemplate.copyWith(
        elements: nextElements,
        elementOrder: nextOrder,
        updatedAt: now,
      );
      _commit(
        ids.length == 1 ? 'Öge sil' : '${ids.length} ögeyi sil',
        prev,
        _Snapshot(nextBase, null),
      );
    } else {
      final v = state.activeVariant!;
      final nextAdded = Map<String, LabelElement>.from(v.addedElements);
      final nextHidden = Set<String>.from(v.hiddenElementIds);
      for (final id in ids) {
        if (nextAdded.containsKey(id)) {
          nextAdded.remove(id);
        } else {
          nextHidden.add(id);
        }
      }
      _commit(
        ids.length == 1
            ? 'Ögeyi varyasyonda gizle/sil'
            : '${ids.length} ögeyi varyasyonda gizle/sil',
        prev,
        _Snapshot(
          state.baseTemplate,
          v.copyWith(
            addedElements: nextAdded,
            hiddenElementIds: nextHidden,
            updatedAt: now,
          ),
        ),
      );
    }
    selectElement(null);
  }

  /// Backward-compatible alias for single/multi deletion.
  void deleteSelectedElement() => deleteSelectedElements();

  /// Applies property changes to one element (Base direct or Variant sparse override).
  void updateElementProperties(
    String elementId,
    Map<String, Object?> changes, {
    String description = 'Özellik güncelle',
    String? coalesceKey,
  }) {
    _commitBatchPropertyChanges(
      {elementId: changes},
      description: description,
      coalesceKey: coalesceKey,
    );
  }

  /// Commits bounding box updates for 1 or N elements in ONE undoable Command.
  void commitMultiBounds(
    Map<String, ElementBounds> updates, {
    String description = 'Konum / boyut değiştir',
  }) {
    if (updates.isEmpty) return;
    final batch = <String, Map<String, Object?>>{
      for (final e in updates.entries) e.key: e.value.toPropertyChanges(),
    };
    _commitBatchPropertyChanges(batch, description: description);
  }

  /// Aligns or distributes currently selected unlocked elements in ONE Command.
  /// When 2+ elements are selected, aligns them relative to the LAST selected anchor!
  void alignSelected(AlignmentAction action) {
    final changes = computeAlignmentChanges(
      selected: state.selectedElements,
      action: action,
      media: state.baseTemplate.media,
      anchorElementId: state.anchorElementId,
    );
    if (changes.isEmpty) return;
    final label = switch (action) {
      AlignmentAction.left => 'Sola hizala',
      AlignmentAction.centerH => 'Yatay ortala',
      AlignmentAction.right => 'Sağa hizala',
      AlignmentAction.top => 'Üste hizala',
      AlignmentAction.centerV => 'Dikey ortala',
      AlignmentAction.bottom => 'Alta hizala',
      AlignmentAction.distributeH => 'Yatay eşit dağıt',
      AlignmentAction.distributeV => 'Dikey eşit dağıt',
    };
    commitMultiBounds(changes, description: label);
  }

  /// Reorders a layer via drag-and-drop using top-first UI indices
  /// (compatible with Flutter 3.41+ [ReorderableListView.onReorderItem], where
  /// [newTopFirstIndex] is already the final post-removal target index).
  /// Works in BOTH Base Template mode and Product (Variant) mode!
  void reorderLayerByTopFirstIndex(int oldTopFirstIndex, int newTopFirstIndex) {
    final currentBottomFirst = state.layersTopFirst.reversed
        .map((e) => e.element.id)
        .toList();
    final count = currentBottomFirst.length;
    if (oldTopFirstIndex < 0 || oldTopFirstIndex >= count) return;

    final targetTopFirst = newTopFirstIndex.clamp(0, count - 1);
    if (targetTopFirst == oldTopFirstIndex) return;

    final oldOrderIdx = count - 1 - oldTopFirstIndex;
    final newOrderIdx = count - 1 - targetTopFirst;
    final movedId = currentBottomFirst.removeAt(oldOrderIdx);
    currentBottomFirst.insert(newOrderIdx, movedId);

    final prev = _Snapshot(state.baseTemplate, state.activeVariant);
    final now = DateTime.now().toUtc();

    if (state.activeVariant == null) {
      final nextBase = state.baseTemplate.copyWith(
        elementOrder: currentBottomFirst,
        updatedAt: now,
      );
      _commit('Katman sırasını değiştir', prev, _Snapshot(nextBase, null));
    } else {
      final v = state.activeVariant!;
      final matchesBase =
          v.addedElements.isEmpty &&
          _listEquals(currentBottomFirst, state.baseTemplate.elementOrder);
      final nextVar = v.copyWith(
        elementOrderOverride: matchesBase ? null : currentBottomFirst,
        clearElementOrderOverride: matchesBase,
        updatedAt: now,
      );
      _commit(
        'Katman sırasını değiştir',
        prev,
        _Snapshot(state.baseTemplate, nextVar),
      );
    }
  }

  /// Moves [elementId] up (`delta > 0`, toward front) or down (`delta < 0`,
  /// toward back) in layer Z-order.
  void reorderLayer(String elementId, int delta) {
    final order = state.layersTopFirst.reversed
        .map((e) => e.element.id)
        .toList();
    final idx = order.indexOf(elementId);
    if (idx < 0) return;
    final target = (idx + delta).clamp(0, order.length - 1);
    if (target == idx) return;

    final prev = _Snapshot(state.baseTemplate, state.activeVariant);
    final now = DateTime.now().toUtc();
    final item = order.removeAt(idx);
    order.insert(target, item);
    if (state.activeVariant == null) {
      final nextBase = state.baseTemplate.copyWith(
        elementOrder: order,
        updatedAt: now,
      );
      _commit(
        delta > 0 ? 'Katmanı öne getir' : 'Katmanı arkaya gönder',
        prev,
        _Snapshot(nextBase, null),
      );
    } else {
      final v = state.activeVariant!;
      final matchesBase =
          v.addedElements.isEmpty &&
          _listEquals(order, state.baseTemplate.elementOrder);
      final nextVar = v.copyWith(
        elementOrderOverride: matchesBase ? null : order,
        clearElementOrderOverride: matchesBase,
        updatedAt: now,
      );
      _commit(
        delta > 0 ? 'Katmanı öne getir' : 'Katmanı arkaya gönder',
        prev,
        _Snapshot(state.baseTemplate, nextVar),
      );
    }
  }

  /// Moves [elementId] to the very front or very back of Z-order.
  void moveLayerToEdge(String elementId, {required bool toFront}) {
    final order = state.layersTopFirst.reversed
        .map((e) => e.element.id)
        .toList();
    final idx = order.indexOf(elementId);
    if (idx < 0) return;
    final target = toFront ? order.length - 1 : 0;
    if (target == idx) return;

    final prev = _Snapshot(state.baseTemplate, state.activeVariant);
    final now = DateTime.now().toUtc();
    final item = order.removeAt(idx);
    if (toFront) {
      order.add(item);
    } else {
      order.insert(0, item);
    }
    if (state.activeVariant == null) {
      final nextBase = state.baseTemplate.copyWith(
        elementOrder: order,
        updatedAt: now,
      );
      _commit(
        toFront ? 'En öne getir' : 'En arkaya gönder',
        prev,
        _Snapshot(nextBase, null),
      );
    } else {
      final v = state.activeVariant!;
      final matchesBase =
          v.addedElements.isEmpty &&
          _listEquals(order, state.baseTemplate.elementOrder);
      final nextVar = v.copyWith(
        elementOrderOverride: matchesBase ? null : order,
        clearElementOrderOverride: matchesBase,
        updatedAt: now,
      );
      _commit(
        toFront ? 'En öne getir' : 'En arkaya gönder',
        prev,
        _Snapshot(state.baseTemplate, nextVar),
      );
    }
  }

  bool _listEquals(List<String> a, List<String> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  /// Toggles the `locked` flag on [elementId].
  void toggleElementLock(String elementId) {
    final layer = state.layersTopFirst
        .where((l) => l.element.id == elementId)
        .firstOrNull;
    if (layer == null) return;
    final nextLocked = !layer.element.locked;
    updateElementProperties(
      elementId,
      {ElementPropertyKeys.locked: nextLocked},
      description: nextLocked ? 'Katmanı kilitle' : 'Katman kilidini aç',
    );
  }

  /// Toggles the `printable` flag on [elementId] (visible in designer, omitted
  /// from thermal/PDF output when false).
  void toggleElementPrintable(String elementId) {
    final layer = state.layersTopFirst
        .where((l) => l.element.id == elementId)
        .firstOrNull;
    if (layer == null) return;
    final nextPrintable = !layer.element.printable;
    updateElementProperties(
      elementId,
      {ElementPropertyKeys.printable: nextPrintable},
      description: nextPrintable
          ? 'Katmanı baskıya dahil et'
          : 'Katmanı baskıdan hariç tut',
    );
  }

  /// Toggles visibility of [elementId] (uses `hiddenElementIds` on Variant so
  /// Base template stays clean!).
  void toggleElementVisibility(String elementId) {
    final prev = _Snapshot(state.baseTemplate, state.activeVariant);
    final now = DateTime.now().toUtc();

    if (state.activeVariant != null &&
        !state.activeVariant!.addedElements.containsKey(elementId)) {
      final v = state.activeVariant!;
      final nextHidden = Set<String>.from(v.hiddenElementIds);
      final hiding = !nextHidden.contains(elementId);
      if (hiding) {
        nextHidden.add(elementId);
      } else {
        nextHidden.remove(elementId);
      }
      _commit(
        hiding ? 'Katmanı varyasyonda gizle' : 'Katmanı varyasyonda göster',
        prev,
        _Snapshot(
          state.baseTemplate,
          v.copyWith(hiddenElementIds: nextHidden, updatedAt: now),
        ),
      );
      if (hiding && state.selectedElementIds.contains(elementId)) {
        final nextSel = state.selectedElementOrder
            .where((id) => id != elementId)
            .toList(growable: false);
        state = state.copyWith(selectedElementOrder: nextSel);
      }
      return;
    }

    final layer = state.layersTopFirst
        .where((l) => l.element.id == elementId)
        .firstOrNull;
    if (layer == null) return;
    final nextVisible = !layer.element.visible;
    updateElementProperties(
      elementId,
      {ElementPropertyKeys.visible: nextVisible},
      description: nextVisible ? 'Katmanı göster' : 'Katmanı gizle',
    );
    if (!nextVisible && state.selectedElementIds.contains(elementId)) {
      final nextSel = state.selectedElementOrder
          .where((id) => id != elementId)
          .toList(growable: false);
      state = state.copyWith(selectedElementOrder: nextSel);
    }
  }

  void resetPropertyToBase(String elementId, String propertyKey) {
    final v = state.activeVariant;
    if (v == null) return;
    final prev = _Snapshot(state.baseTemplate, v);
    final nextVar = _resolver.resetPropertyOverride(
      variant: v,
      elementId: elementId,
      propertyKey: propertyKey,
    );
    _commit(
      'Özelliği Base\'e sıfırla',
      prev,
      _Snapshot(state.baseTemplate, nextVar),
    );
  }

  void resetElementToBase(String elementId) {
    final v = state.activeVariant;
    if (v == null) return;
    final prev = _Snapshot(state.baseTemplate, v);
    final nextVar = _resolver.resetElementOverrides(
      variant: v,
      elementId: elementId,
    );
    _commit(
      'Ögeyi Base\'e sıfırla',
      prev,
      _Snapshot(state.baseTemplate, nextVar),
    );
  }

  void undo() {
    final current = _Snapshot(state.baseTemplate, state.activeVariant);
    final prev = _history.undo(current);
    _applySnapshot(prev, isDirty: true);
  }

  void redo() {
    final current = _Snapshot(state.baseTemplate, state.activeVariant);
    final next = _history.redo(current);
    _applySnapshot(next, isDirty: true);
  }

  Future<void> saveChanges() async {
    final ws = _ref.read(workspaceProvider.notifier);
    if (state.activeVariant == null) {
      final savedBase = await ws.saveBaseTemplate(state.baseTemplate);
      state = state.copyWith(
        baseTemplate: savedBase,
        effective: _resolver.resolve(savedBase, null),
        isDirty: false,
      );
    } else {
      final savedVar = await ws.saveVariant(state.activeVariant!);
      state = state.copyWith(
        activeVariant: savedVar,
        effective: _resolver.resolve(state.baseTemplate, savedVar),
        isDirty: false,
      );
    }
  }

  Future<int> promoteToBase({
    required bool promoteAll,
    String? elementId,
    String? propertyKey,
  }) async {
    final v = state.activeVariant;
    if (v == null) return 0;
    final ws = _ref.read(workspaceProvider.notifier);
    await ws.saveVariant(v);
    final count = await ws.promoteVariantToBase(
      base: state.baseTemplate,
      variant: v,
      promoteAll: promoteAll,
      elementId: elementId,
      propertyKey: propertyKey,
    );
    final updatedWs = _ref.read(workspaceProvider);
    final freshBase = updatedWs.baseTemplates.firstWhere(
      (b) => b.id == state.baseTemplate.id,
      orElse: () => state.baseTemplate,
    );
    final freshVar = updatedWs.variants.firstWhere(
      (item) => item.id == v.id,
      orElse: () => v,
    );
    openDocument(base: freshBase, variant: freshVar);
    return count;
  }

  void _commitBatchPropertyChanges(
    Map<String, Map<String, Object?>> batch, {
    required String description,
    String? coalesceKey,
  }) {
    if (batch.isEmpty) return;
    final prev = _Snapshot(state.baseTemplate, state.activeVariant);
    final now = DateTime.now().toUtc();

    if (state.activeVariant == null) {
      final nextElements = Map<String, LabelElement>.from(
        state.baseTemplate.elements,
      );
      for (final entry in batch.entries) {
        final current = nextElements[entry.key];
        if (current == null) continue;
        nextElements[entry.key] = current.applyPropertyOverrides(entry.value);
      }
      final nextBase = state.baseTemplate.copyWith(
        elements: nextElements,
        updatedAt: now,
      );
      _commit(
        description,
        prev,
        _Snapshot(nextBase, null),
        coalesceKey: coalesceKey,
      );
    } else {
      var nextVar = state.activeVariant!;
      for (final entry in batch.entries) {
        for (final prop in entry.value.entries) {
          nextVar = _resolver.setElementPropertyOverride(
            base: state.baseTemplate,
            variant: nextVar,
            elementId: entry.key,
            propertyKey: prop.key,
            newValue: prop.value,
            now: now,
          );
        }
      }
      _commit(
        description,
        prev,
        _Snapshot(state.baseTemplate, nextVar),
        coalesceKey: coalesceKey,
      );
    }
  }

  void _commit(
    String description,
    _Snapshot before,
    _Snapshot after, {
    String? coalesceKey,
  }) {
    final next = _history.run(
      LambdaEditorCommand<_Snapshot>(
        description: description,
        coalesceKey: coalesceKey,
        onExecute: (_) => after,
        onUndo: (_) => before,
      ),
      before,
    );
    _applySnapshot(next, isDirty: true);
  }

  void _applySnapshot(_Snapshot snap, {required bool isDirty}) {
    final effective = _resolver.resolve(snap.base, snap.variant);
    final validIds = effective.elements.map((e) => e.id).toSet();
    final keptSelection = state.selectedElementOrder
        .where(validIds.contains)
        .toList(growable: false);
    state = state.copyWith(
      baseTemplate: snap.base,
      activeVariant: snap.variant,
      clearActiveVariant: snap.variant == null,
      effective: effective,
      selectedElementOrder: keptSelection,
      isDirty: isDirty,
    );
  }
}

final designerProvider =
    StateNotifierProvider<DesignerController, DesignerState>(
      (ref) => DesignerController(ref),
    );
