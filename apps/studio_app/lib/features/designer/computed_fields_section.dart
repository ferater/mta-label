/// Clean NiceLabel-inspired Visual Concatenation / Computed Field Builder
/// (`Birleştir` — `Hesaplanan Alanlar`) for Base Templates.
///
/// Layout mirrors the crisp 3-section industrial workflow:
/// 1. `Hakkında` (Ad, Açıklama)
/// 2. `Giriş Veri Kaynakları` (`+ Veri kaynağı ekle`, `+ Sabit metin ekle`,
///    single-line compact list with right-side `▲ / ▼ / ✎ / ✕` controls)
/// 3. `Çıkış Ayarları` (`Ayraç`, `Boş değerleri yoksay`, & live output preview)
library;

import 'package:material_ui/material_ui.dart';
import 'package:mta_label_domain/mta_label_domain.dart';

import '../../core/widgets/touch_inputs.dart';
import 'designer_controller.dart';
import 'designer_palette_layers_pane.dart';

/// Human-friendly Turkish label for a [ComputedPartTransform].
String computedTransformLabel(ComputedPartTransform t) => switch (t) {
  ComputedPartTransform.none => 'Dönüşüm Yok (Olduğu Gibi)',
  ComputedPartTransform.right => 'Son N Karakter',
  ComputedPartTransform.left => 'İlk N Karakter',
  ComputedPartTransform.slice => 'Belirli Aralık Kes',
  ComputedPartTransform.digitsOnly => 'Sadece Rakamlar (0–9)',
  ComputedPartTransform.lettersOnly => 'Sadece Harfler',
  ComputedPartTransform.padLeft => 'Başına Sıfır/Karakter Ekle (Pad)',
  ComputedPartTransform.removePrefix => 'Ön Eki Sil',
  ComputedPartTransform.upper => 'BÜYÜK HARF',
  ComputedPartTransform.lower => 'küçük harf',
  ComputedPartTransform.trim => 'Boşlukları Temizle',
};

/// Concise badge summary for a [ComputedFieldPart]'s transform rule.
String _shortTransformBadge(ComputedFieldPart p) => switch (p.transform) {
  ComputedPartTransform.none => '',
  ComputedPartTransform.right => 'Son ${p.paramInt}',
  ComputedPartTransform.left => 'İlk ${p.paramInt}',
  ComputedPartTransform.slice =>
    p.paramInt2 > 0 ? 'Kes ${p.paramInt}:${p.paramInt2}' : 'Kes ${p.paramInt}+',
  ComputedPartTransform.digitsOnly => 'Rakamlar',
  ComputedPartTransform.lettersOnly => 'Harfler',
  ComputedPartTransform.padLeft => 'Pad ${p.paramInt}',
  ComputedPartTransform.removePrefix => '-"${p.paramText}"',
  ComputedPartTransform.upper => 'BÜYÜK',
  ComputedPartTransform.lower => 'küçük',
  ComputedPartTransform.trim => 'Trim',
};

/// Result returned by [showComputedFieldBuilderDialog].
class ComputedFieldBuildResult {
  const ComputedFieldBuildResult({
    required this.definition,
    this.seedDefaults = const {},
  });

  final ComputedFieldDefinition definition;
  final Map<String, String> seedDefaults;
}

/// Opens the clean NiceLabel-style `Birleştir` dialog to create or edit a
/// [ComputedFieldDefinition].
Future<ComputedFieldBuildResult?> showComputedFieldBuilderDialog({
  required BuildContext context,
  required DesignerState state,
  ComputedFieldDefinition? existing,
}) {
  return showDialog<ComputedFieldBuildResult>(
    context: context,
    barrierDismissible: false,
    builder: (ctx) => _ComputedFieldBuilderDialog(
      state: state,
      existing: existing,
    ),
  );
}

/// Inspector section displayed inside the Base Media Inspector listing all
/// computed fields on the active template with live resolved previews.
class ComputedFieldsInspectorSection extends StatelessWidget {
  const ComputedFieldsInspectorSection({
    super.key,
    required this.state,
    required this.ctrl,
  });

  final DesignerState state;
  final DesignerController ctrl;

  static const _varEngine = VariableEngine();

  @override
  Widget build(BuildContext context) {
    final fields = state.baseTemplate.computedFields;
    final previewFields = <String, String>{
      ...state.baseTemplate.defaultFieldValues,
      ...?state.activeVariant?.fieldValues,
    };
    final previewCounters = <String, String>{
      for (final entry in state.baseTemplate.counterDefaults.entries)
        entry.key: entry.value.formatValue(entry.value.startValue),
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Divider(height: 28),
        Row(
          children: [
            const Icon(Icons.functions, size: 17, color: Color(0xFFA78BFA)),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                'Hesaplanan Alanlar (${fields.length})',
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.titleSmall,
              ),
            ),
            TextButton.icon(
              onPressed: () => _openBuilder(context),
              icon: const Icon(Icons.add, size: 16),
              label: const Text('Yeni'),
              style: TextButton.styleFrom(
                visualDensity: VisualDensity.compact,
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        const Text(
          'Birden fazla veri kaynağını birleştirip parçalayarak otomatik '
          'alanlar (ör. Lot No: 261203503) oluşturabilirsiniz.',
          style: TextStyle(fontSize: 11, color: Color(0xFF94A3B8)),
        ),
        const SizedBox(height: 8),
        if (fields.isEmpty)
          OutlinedButton.icon(
            onPressed: () => _openBuilder(context),
            icon: const Icon(Icons.merge_type, size: 16),
            label: const Text('Birleştir / Hesaplanan Alan Oluştur'),
          )
        else
          for (final entry in fields.entries)
            _buildCard(
              context,
              entry.value,
              _varEngine.evaluateComputedField(
                entry.value,
                fields: previewFields,
                counterValues: previewCounters,
              ),
            ),
      ],
    );
  }

  Widget _buildCard(
    BuildContext context,
    ComputedFieldDefinition def,
    String liveValue,
  ) {
    final displayTitle = def.label.isNotEmpty ? def.label : def.key;
    final card = Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Theme.of(context).dividerColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Padding(
                padding: EdgeInsets.only(right: 6),
                child: Tooltip(
                  message: 'Tuvale sürükleyip bırakabilirsiniz',
                  child: Icon(
                    Icons.drag_indicator,
                    size: 16,
                    color: Color(0xFFA78BFA),
                  ),
                ),
              ),
              Expanded(
                child: Text(
                  def.label.isNotEmpty
                      ? '${def.label} ({{${def.key}}})'
                      : '{{${def.key}}}',
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 12,
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Katmana / Tuvale Ekle',
                visualDensity: VisualDensity.compact,
                icon: const Icon(
                  Icons.add_box_outlined,
                  size: 16,
                  color: Color(0xFF10B981),
                ),
                onPressed: () => ctrl.addComputedFieldToCanvas(def),
              ),
              IconButton(
                tooltip: 'Düzenle',
                visualDensity: VisualDensity.compact,
                icon: const Icon(Icons.edit_outlined, size: 16),
                onPressed: () => _openBuilder(context, existing: def),
              ),
              IconButton(
                tooltip: 'Sil',
                visualDensity: VisualDensity.compact,
                icon: const Icon(Icons.delete_outline, size: 16),
                onPressed: () => ctrl.removeComputedField(def.key),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
            decoration: BoxDecoration(
              color: const Color(0xFFA78BFA).withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Row(
              children: [
                const Text(
                  'Sonuç: ',
                  style: TextStyle(fontSize: 11, color: Color(0xFF94A3B8)),
                ),
                Expanded(
                  child: Text(
                    liveValue.isEmpty ? '(Kaynak değer bekleniyor)' : liveValue,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFFC4B5FD),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );

    return Draggable<CanvasDropPayload>(
      data: FieldTokenDropPayload(
        name: displayTitle,
        textTemplate: '{{${def.key}}}',
      ),
      dragAnchorStrategy: pointerDragAnchorStrategy,
      feedback: Material(
        elevation: 6,
        borderRadius: BorderRadius.circular(8),
        color: const Color(0xFF7C3AED).withValues(alpha: 0.94),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.functions, size: 16, color: Colors.white),
              const SizedBox(width: 6),
              Text(
                liveValue.isNotEmpty
                    ? '$displayTitle ($liveValue)'
                    : '{{${def.key}}}',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
      childWhenDragging: Opacity(opacity: 0.45, child: card),
      child: card,
    );
  }

  Future<void> _openBuilder(
    BuildContext context, {
    ComputedFieldDefinition? existing,
  }) async {
    final result = await showComputedFieldBuilderDialog(
      context: context,
      state: state,
      existing: existing,
    );
    if (result != null) {
      ctrl.upsertComputedField(
        result.definition,
        previousKey: existing?.key,
        seedDefaults: result.seedDefaults,
        autoAddLayer: existing == null,
      );
    }
  }
}

class _ComputedFieldBuilderDialog extends StatefulWidget {
  const _ComputedFieldBuilderDialog({
    required this.state,
    this.existing,
  });

  final DesignerState state;
  final ComputedFieldDefinition? existing;

  @override
  State<_ComputedFieldBuilderDialog> createState() =>
      _ComputedFieldBuilderDialogState();
}

class _ComputedFieldBuilderDialogState
    extends State<_ComputedFieldBuilderDialog> {
  static const _varEngine = VariableEngine();
  static final RegExp _validKeyRegex = RegExp(r'^[a-zA-Z_][a-zA-Z0-9_]*$');

  late final TextEditingController _keyCtrl;
  late final TextEditingController _descCtrl;
  late final TextEditingController _sepCtrl;
  late List<ComputedFieldPart> _parts;
  late bool _ignoreEmptyValues;
  int? _selectedIndex;
  final Map<String, String> _sampleValues = {};
  String? _errorText;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    _keyCtrl = TextEditingController(text: existing?.key ?? 'lot_no');
    _descCtrl = TextEditingController(text: existing?.label ?? '');
    _sepCtrl = TextEditingController(text: existing?.separator ?? '');
    _ignoreEmptyValues = existing?.ignoreEmptyValues ?? true;
    _parts = existing != null
        ? List<ComputedFieldPart>.from(existing.parts)
        : <ComputedFieldPart>[];
    _selectedIndex = _parts.isNotEmpty ? 0 : null;
    _sampleValues.addAll(widget.state.baseTemplate.defaultFieldValues);
    if (widget.state.activeVariant != null) {
      _sampleValues.addAll(widget.state.activeVariant!.fieldValues);
    }
  }

  @override
  void dispose() {
    _keyCtrl.dispose();
    _descCtrl.dispose();
    _sepCtrl.dispose();
    super.dispose();
  }

  List<String> get _knownVariables {
    final keys = <String>{
      ..._varEngine.extractFieldKeys(
        widget.state.baseTemplate.elements.values,
        computedFields: widget.state.baseTemplate.computedFields,
      ),
      ...widget.state.baseTemplate.defaultFieldValues.keys,
      ..._sampleValues.keys,
    }..remove(_keyCtrl.text.trim());
    return keys.toList()..sort();
  }

  List<String> get _knownCounters {
    final keys = <String>{
      ..._varEngine.extractCounterKeys(
        widget.state.baseTemplate.elements.values,
        computedFields: widget.state.baseTemplate.computedFields,
      ),
      ...widget.state.baseTemplate.counterDefaults.keys,
      'serial',
      'sira',
    };
    return keys.toList()..sort();
  }

  Map<String, String> get _previewCounters => {
    for (final e in widget.state.baseTemplate.counterDefaults.entries)
      e.key: e.value.formatValue(e.value.startValue),
    'sira': '03',
    'serial': '00001',
  };

  void _loadLotPreset() {
    setState(() {
      _keyCtrl.text = 'lot_no';
      _descCtrl.text = 'Lot Numarası';
      _sepCtrl.text = '';
      _ignoreEmptyValues = true;
      _parts = const [
        ComputedFieldPart(
          source: ComputedPartSource.variable,
          value: 'uretim_yili',
          transform: ComputedPartTransform.right,
          paramInt: 2,
        ),
        ComputedFieldPart(
          source: ComputedPartSource.variable,
          value: 'uretim_ayi',
          transform: ComputedPartTransform.padLeft,
          paramInt: 2,
          paramText: '0',
        ),
        ComputedFieldPart(
          source: ComputedPartSource.variable,
          value: 'urun_kodu',
          transform: ComputedPartTransform.digitsOnly,
        ),
        ComputedFieldPart(
          source: ComputedPartSource.variable,
          value: 'sira_no',
          transform: ComputedPartTransform.padLeft,
          paramInt: 2,
          paramText: '0',
        ),
      ];
      _selectedIndex = 0;
      _sampleValues.putIfAbsent('uretim_yili', () => '2026');
      _sampleValues.putIfAbsent('uretim_ayi', () => '12');
      _sampleValues.putIfAbsent('urun_kodu', () => 'RM035');
      _sampleValues.putIfAbsent('sira_no', () => '03');
      _errorText = null;
    });
  }

  Future<void> _addDataSource() async {
    final result = await showDialog<_PartDialogResult>(
      context: context,
      builder: (ctx) => _PartEditorDialog(
        knownVariables: _knownVariables,
        knownCounters: _knownCounters,
        sampleValues: _sampleValues,
        previewCounters: _previewCounters,
      ),
    );
    if (result == null) return;
    setState(() {
      _parts = [..._parts, result.part];
      if (result.sampleKey != null && result.sampleValue != null) {
        _sampleValues[result.sampleKey!] = result.sampleValue!;
      }
      _selectedIndex = _parts.length - 1;
      _errorText = null;
    });
  }

  Future<void> _addLiteralText() async {
    final ctrl = TextEditingController();
    final text = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Sabit Metin Ekle'),
        content: SizedBox(
          width: 340,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextField(
                controller: ctrl,
                autofocus: true,
                decoration: const InputDecoration(
                  labelText: 'Sabit Metin',
                  hintText: 'Örn: -, /, LOT, TR',
                  border: OutlineInputBorder(),
                  isDense: true,
                ),
                onSubmitted: (v) => Navigator.pop(ctx, v),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final preset in const ['-', '/', '.', '_', ' ', 'L'])
                    ActionChip(
                      label: Text(preset == ' ' ? 'Boşluk' : preset),
                      visualDensity: VisualDensity.compact,
                      onPressed: () => Navigator.pop(ctx, preset),
                    ),
                ],
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('İptal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, ctrl.text),
            child: const Text('Ekle'),
          ),
        ],
      ),
    );
    ctrl.dispose();
    if (text == null || text.isEmpty) return;
    setState(() {
      _parts = [
        ..._parts,
        ComputedFieldPart(source: ComputedPartSource.literal, value: text),
      ];
      _selectedIndex = _parts.length - 1;
      _errorText = null;
    });
  }

  Future<void> _editSelectedPart([int? explicitIndex]) async {
    final idx = explicitIndex ?? _selectedIndex;
    if (idx == null || idx < 0 || idx >= _parts.length) return;
    final current = _parts[idx];
    final result = await showDialog<_PartDialogResult>(
      context: context,
      builder: (ctx) => _PartEditorDialog(
        existing: current,
        knownVariables: _knownVariables,
        knownCounters: _knownCounters,
        sampleValues: _sampleValues,
        previewCounters: _previewCounters,
      ),
    );
    if (result == null) return;
    setState(() {
      final copy = List<ComputedFieldPart>.from(_parts);
      copy[idx] = result.part;
      _parts = copy;
      if (result.sampleKey != null && result.sampleValue != null) {
        _sampleValues[result.sampleKey!] = result.sampleValue!;
      }
    });
  }

  void _moveSelected(int delta) {
    final idx = _selectedIndex;
    if (idx == null) return;
    final target = idx + delta;
    if (target < 0 || target >= _parts.length) return;
    setState(() {
      final copy = List<ComputedFieldPart>.from(_parts);
      final item = copy.removeAt(idx);
      copy.insert(target, item);
      _parts = copy;
      _selectedIndex = target;
    });
  }

  void _deleteSelected() {
    final idx = _selectedIndex;
    if (idx == null || idx < 0 || idx >= _parts.length) return;
    setState(() {
      final copy = List<ComputedFieldPart>.from(_parts)..removeAt(idx);
      _parts = copy;
      if (copy.isEmpty) {
        _selectedIndex = null;
      } else {
        _selectedIndex = idx >= copy.length ? copy.length - 1 : idx;
      }
    });
  }

  void _save() {
    final key = _keyCtrl.text.trim();
    if (key.isEmpty) {
      setState(() => _errorText = 'Alan adı zorunludur (ör. lot_no).');
      return;
    }
    if (!_validKeyRegex.hasMatch(key)) {
      setState(
        () => _errorText =
            'Sadece harf, rakam ve alt çizgi (_) kullanın; rakamla başlamayın.',
      );
      return;
    }
    if (_parts.isEmpty) {
      setState(() => _errorText = 'En az 1 giriş veri kaynağı ekleyin.');
      return;
    }
    final def = ComputedFieldDefinition(
      key: key,
      label: _descCtrl.text.trim(),
      parts: _parts,
      separator: _sepCtrl.text,
      ignoreEmptyValues: _ignoreEmptyValues,
    );
    final seedDefaults = <String, String>{
      for (final dep in def.referencedVariableKeys)
        if ((_sampleValues[dep] ?? '').isNotEmpty) dep: _sampleValues[dep]!,
    };
    Navigator.pop(
      context,
      ComputedFieldBuildResult(definition: def, seedDefaults: seedDefaults),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final previewDef = ComputedFieldDefinition(
      key: _keyCtrl.text.trim(),
      label: _descCtrl.text.trim(),
      parts: _parts,
      separator: _sepCtrl.text,
      ignoreEmptyValues: _ignoreEmptyValues,
    );
    final now = DateTime.now();
    final counters = _previewCounters;
    final liveCombined = _varEngine.evaluateComputedField(
      previewDef,
      fields: _sampleValues,
      counterValues: counters,
      now: now,
    );

    final selIdx = _selectedIndex;
    final canMoveUp = selIdx != null && selIdx > 0;
    final canMoveDown = selIdx != null && selIdx < _parts.length - 1;
    final hasSelection = selIdx != null && selIdx >= 0 && selIdx < _parts.length;

    return AlertDialog(
      titlePadding: const EdgeInsets.fromLTRB(20, 16, 12, 8),
      title: Row(
        children: [
          const Icon(Icons.merge_type, color: Color(0xFFA78BFA)),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              widget.existing == null
                  ? 'Birleştir — Yeni Hesaplanan Alan'
                  : 'Birleştir — {{${widget.existing!.key}}}',
              overflow: TextOverflow.ellipsis,
            ),
          ),
          if (widget.existing == null)
            TextButton.icon(
              onPressed: _loadLotPreset,
              icon: const Icon(Icons.auto_fix_high, size: 15),
              label: const Text(
                'Örnek: Lot No (261203503)',
                style: TextStyle(fontSize: 11),
              ),
              style: TextButton.styleFrom(
                visualDensity: VisualDensity.compact,
              ),
            ),
        ],
      ),
      content: SizedBox(
        width: 540,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // ── 1. Hakkında ────────────────────────────────────────────────
              const _SectionHeader(title: 'Hakkında'),
              const SizedBox(height: 8),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: TextField(
                      controller: _keyCtrl,
                      decoration: InputDecoration(
                        labelText: 'Ad (Alan Kodu) *',
                        hintText: 'ör. lot_no',
                        border: const OutlineInputBorder(),
                        isDense: true,
                        errorText: _errorText,
                      ),
                      onChanged: (_) => setState(() => _errorText = null),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      controller: _descCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Açıklama',
                        hintText: 'ör. Lot Numarası',
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                    ),
                  ),
                ],
              ),
              const Padding(
                padding: EdgeInsets.only(top: 5),
                child: Text(
                  'İsimlendirmede sadece harf, rakam ve alt çizgi (_) kullanın; rakamla başlamayın.',
                  style: TextStyle(fontSize: 11, color: Color(0xFF94A3B8)),
                ),
              ),
              const SizedBox(height: 16),

              // ── 2. Giriş Veri Kaynakları ───────────────────────────────────
              const _SectionHeader(title: 'Giriş Veri Kaynakları'),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: FilledButton.tonalIcon(
                      onPressed: _addDataSource,
                      icon: const Icon(
                        Icons.add_circle_outline,
                        size: 18,
                        color: Color(0xFF10B981),
                      ),
                      label: const Text('Veri kaynağı ekle'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _addLiteralText,
                      icon: const Icon(
                        Icons.add,
                        size: 18,
                        color: Color(0xFF10B981),
                      ),
                      label: const Text('Sabit metin ekle'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Compact single-row sources list (NiceLabel-style)
                  Expanded(
                    child: Container(
                      height: 196,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: theme.dividerColor),
                        color: cs.surfaceContainerHighest.withValues(alpha: 0.2),
                      ),
                      child: _parts.isEmpty
                          ? const Center(
                              child: Padding(
                                padding: EdgeInsets.all(16),
                                child: Text(
                                  'Henüz veri kaynağı eklenmedi.\n'
                                  'Yukarıdan veri kaynağı veya sabit metin ekleyin.',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Color(0xFF94A3B8),
                                  ),
                                ),
                              ),
                            )
                          : ListView.separated(
                              itemCount: _parts.length,
                              separatorBuilder: (_, _) =>
                                  Divider(height: 1, color: theme.dividerColor),
                              itemBuilder: (ctx, i) {
                                final part = _parts[i];
                                final isSelected = selIdx == i;
                                final out = _varEngine.evaluateComputedPart(
                                  part,
                                  fields: _sampleValues,
                                  counterValues: counters,
                                  now: now,
                                );
                                final badge = _shortTransformBadge(part);
                                return InkWell(
                                  onTap: () =>
                                      setState(() => _selectedIndex = i),
                                  onDoubleTap: () => _editSelectedPart(i),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 8,
                                    ),
                                    color: isSelected
                                        ? cs.primaryContainer.withValues(
                                            alpha: 0.55,
                                          )
                                        : Colors.transparent,
                                    child: Row(
                                      children: [
                                        Icon(
                                          _sourceIcon(part.source),
                                          size: 16,
                                          color: _sourceColor(part.source),
                                        ),
                                        const SizedBox(width: 8),
                                        Expanded(
                                          child: Text(
                                            _sourceDisplayTitle(part),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              fontSize: 13,
                                              fontWeight: isSelected
                                                  ? FontWeight.w600
                                                  : FontWeight.w500,
                                            ),
                                          ),
                                        ),
                                        if (badge.isNotEmpty) ...[
                                          const SizedBox(width: 6),
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 6,
                                              vertical: 2,
                                            ),
                                            decoration: BoxDecoration(
                                              color: const Color(
                                                0xFFA78BFA,
                                              ).withValues(alpha: 0.2),
                                              borderRadius:
                                                  BorderRadius.circular(4),
                                            ),
                                            child: Text(
                                              badge,
                                              style: const TextStyle(
                                                fontSize: 10,
                                                fontWeight: FontWeight.w600,
                                                color: Color(0xFFC4B5FD),
                                              ),
                                            ),
                                          ),
                                        ],
                                        const SizedBox(width: 8),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 6,
                                            vertical: 2,
                                          ),
                                          decoration: BoxDecoration(
                                            color: cs.surfaceContainerHighest,
                                            borderRadius: BorderRadius.circular(
                                              4,
                                            ),
                                          ),
                                          child: Text(
                                            out.isEmpty ? '∅' : out,
                                            style: const TextStyle(
                                              fontSize: 11,
                                              fontWeight: FontWeight.w600,
                                              color: Color(0xFF38BDF8),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              },
                            ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  // Right-side NiceLabel action rail (▲ / ▼ / ✎ / ✕)
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _RailActionButton(
                        tooltip: 'Yukarı Taşı',
                        icon: Icons.keyboard_arrow_up,
                        onPressed: canMoveUp ? () => _moveSelected(-1) : null,
                      ),
                      const SizedBox(height: 6),
                      _RailActionButton(
                        tooltip: 'Aşağı Taşı',
                        icon: Icons.keyboard_arrow_down,
                        onPressed: canMoveDown ? () => _moveSelected(1) : null,
                      ),
                      const SizedBox(height: 6),
                      _RailActionButton(
                        tooltip: 'Düzenle / Dönüşüm',
                        icon: Icons.edit_outlined,
                        onPressed: hasSelection ? _editSelectedPart : null,
                      ),
                      const SizedBox(height: 6),
                      _RailActionButton(
                        tooltip: 'Sil',
                        icon: Icons.close,
                        color: const Color(0xFFEF4444),
                        onPressed: hasSelection ? _deleteSelected : null,
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // ── 3. Çıkış Ayarları ──────────────────────────────────────────
              const _SectionHeader(title: 'Çıkış Ayarları'),
              const SizedBox(height: 8),
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  SizedBox(
                    width: 120,
                    child: TextField(
                      controller: _sepCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Ayraç',
                        hintText: 'Yok',
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                      onChanged: (_) => setState(() {}),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Wrap(
                      spacing: 4,
                      runSpacing: 4,
                      children: [
                        for (final preset in const [
                          ('', 'Yok'),
                          ('-', '-'),
                          ('/', '/'),
                          ('.', '.'),
                          (' ', 'Boşluk'),
                        ])
                          ChoiceChip(
                            label: Text(
                              preset.$2,
                              style: const TextStyle(fontSize: 11),
                            ),
                            visualDensity: VisualDensity.compact,
                            selected: _sepCtrl.text == preset.$1,
                            onSelected: (_) => setState(() {
                              _sepCtrl.text = preset.$1;
                            }),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              TouchBoolTabs(
                label: 'Boş değerleri yoksay',
                value: _ignoreEmptyValues,
                falseLabel: 'Dahil Et',
                trueLabel: 'Yoksay',
                onChanged: (v) => setState(() => _ignoreEmptyValues = v),
              ),
              const SizedBox(height: 12),
              // Clean live output preview strip
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 9,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFA78BFA).withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: const Color(0xFFA78BFA).withValues(alpha: 0.45),
                  ),
                ),
                child: Row(
                  children: [
                    const Text(
                      'Canlı Sonuç:',
                      style: TextStyle(
                        fontSize: 12,
                        color: Color(0xFF94A3B8),
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        liveCombined.isEmpty ? '(boş)' : liveCombined,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFFC4B5FD),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('İptal'),
        ),
        FilledButton.icon(
          onPressed: _save,
          icon: const Icon(Icons.check, size: 18),
          label: const Text('Alanı Kaydet'),
        ),
      ],
    );
  }

  static IconData _sourceIcon(ComputedPartSource src) => switch (src) {
    ComputedPartSource.variable => Icons.data_object,
    ComputedPartSource.date => Icons.calendar_today_outlined,
    ComputedPartSource.counter => Icons.pin_outlined,
    ComputedPartSource.literal => Icons.text_fields,
  };

  static Color _sourceColor(ComputedPartSource src) => switch (src) {
    ComputedPartSource.variable => const Color(0xFF10B981),
    ComputedPartSource.date => const Color(0xFF38BDF8),
    ComputedPartSource.counter => const Color(0xFFF59E0B),
    ComputedPartSource.literal => const Color(0xFF94A3B8),
  };

  static String _sourceDisplayTitle(ComputedFieldPart part) =>
      switch (part.source) {
        ComputedPartSource.variable => part.value,
        ComputedPartSource.date => 'Tarih (${part.value})',
        ComputedPartSource.counter => 'Sayaç: ${part.value}',
        ComputedPartSource.literal => '"${part.value}"',
      };
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(
          title,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: Theme.of(context).colorScheme.primary,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(child: Divider(color: Theme.of(context).dividerColor)),
      ],
    );
  }
}

class _RailActionButton extends StatelessWidget {
  const _RailActionButton({
    required this.tooltip,
    required this.icon,
    required this.onPressed,
    this.color,
  });

  final String tooltip;
  final IconData icon;
  final VoidCallback? onPressed;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: SizedBox(
        width: 40,
        height: 40,
        child: OutlinedButton(
          onPressed: onPressed,
          style: OutlinedButton.styleFrom(
            padding: EdgeInsets.zero,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
          ),
          child: Icon(
            icon,
            size: 18,
            color: onPressed != null ? color : null,
          ),
        ),
      ),
    );
  }
}

class _PartDialogResult {
  const _PartDialogResult({
    required this.part,
    this.sampleKey,
    this.sampleValue,
  });

  final ComputedFieldPart part;
  final String? sampleKey;
  final String? sampleValue;
}

/// Focused sub-dialog for adding or editing a single data source + transform.
class _PartEditorDialog extends StatefulWidget {
  const _PartEditorDialog({
    this.existing,
    required this.knownVariables,
    required this.knownCounters,
    required this.sampleValues,
    required this.previewCounters,
  });

  final ComputedFieldPart? existing;
  final List<String> knownVariables;
  final List<String> knownCounters;
  final Map<String, String> sampleValues;
  final Map<String, String> previewCounters;

  @override
  State<_PartEditorDialog> createState() => _PartEditorDialogState();
}

class _PartEditorDialogState extends State<_PartEditorDialog> {
  static const _varEngine = VariableEngine();

  late ComputedFieldPart _part;
  late String _sampleValue;

  @override
  void initState() {
    super.initState();
    _part =
        widget.existing ??
        ComputedFieldPart(
          source: ComputedPartSource.variable,
          value: widget.knownVariables.isNotEmpty
              ? widget.knownVariables.first
              : 'urun_kodu',
        );
    _sampleValue = widget.sampleValues[_part.value.trim()] ?? '';
  }

  @override
  Widget build(BuildContext context) {
    final fieldsForPreview = <String, String>{
      ...widget.sampleValues,
      if (_part.source == ComputedPartSource.variable &&
          _part.value.trim().isNotEmpty)
        _part.value.trim(): _sampleValue,
    };
    final output = _varEngine.evaluateComputedPart(
      _part,
      fields: fieldsForPreview,
      counterValues: widget.previewCounters,
    );

    return AlertDialog(
      title: Text(
        widget.existing == null ? 'Veri Kaynağı Ekle' : 'Veri Kaynağını Düzenle',
      ),
      content: SizedBox(
        width: 440,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TouchSegmentedTabs<ComputedPartSource>(
                label: 'Kaynak Türü',
                value: _part.source,
                options: const [
                  TouchTabOption(
                    value: ComputedPartSource.variable,
                    label: 'Değişken',
                  ),
                  TouchTabOption(value: ComputedPartSource.date, label: 'Tarih'),
                  TouchTabOption(
                    value: ComputedPartSource.counter,
                    label: 'Sayaç',
                  ),
                  TouchTabOption(
                    value: ComputedPartSource.literal,
                    label: 'Sabit',
                  ),
                ],
                onChanged: (src) {
                  final nextVal = switch (src) {
                    ComputedPartSource.variable =>
                      widget.knownVariables.isNotEmpty
                          ? widget.knownVariables.first
                          : 'urun_kodu',
                    ComputedPartSource.date => 'yy',
                    ComputedPartSource.counter =>
                      widget.knownCounters.isNotEmpty
                          ? widget.knownCounters.first
                          : 'sira',
                    ComputedPartSource.literal => '-',
                  };
                  setState(() {
                    _part = _part.copyWith(source: src, value: nextVal);
                    _sampleValue = widget.sampleValues[nextVal] ?? '';
                  });
                },
              ),
              const SizedBox(height: 12),
              if (_part.source == ComputedPartSource.variable) ...[
                if (widget.knownVariables.isNotEmpty) ...[
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      for (final vKey in widget.knownVariables.take(10))
                        ChoiceChip(
                          label: Text(vKey, style: const TextStyle(fontSize: 11)),
                          visualDensity: VisualDensity.compact,
                          selected: _part.value == vKey,
                          onSelected: (_) => setState(() {
                            _part = _part.copyWith(value: vKey);
                            _sampleValue = widget.sampleValues[vKey] ?? '';
                          }),
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                ],
                Row(
                  children: [
                    Expanded(
                      child: LiveTextField(
                        fieldKey: ValueKey('pe_var_${_part.source.name}'),
                        initialValue: _part.value,
                        decoration: const InputDecoration(
                          labelText: 'Değişken Adı',
                          hintText: 'ör. urun_kodu',
                          border: OutlineInputBorder(),
                          isDense: true,
                        ),
                        onChanged: (v) => setState(() {
                          _part = _part.copyWith(value: v.trim());
                          _sampleValue = widget.sampleValues[v.trim()] ?? _sampleValue;
                        }),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: LiveTextField(
                        fieldKey: ValueKey('pe_samp_${_part.value}'),
                        initialValue: _sampleValue,
                        decoration: const InputDecoration(
                          labelText: 'Örnek Değer',
                          hintText: 'ör. RM035',
                          border: OutlineInputBorder(),
                          isDense: true,
                        ),
                        onChanged: (v) => setState(() => _sampleValue = v),
                      ),
                    ),
                  ],
                ),
              ] else if (_part.source == ComputedPartSource.date) ...[
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final preset in const [
                      ('yy', 'Yıl (26)'),
                      ('yyyy', 'Yıl (2026)'),
                      ('MM', 'Ay (12)'),
                      ('dd', 'Gün (30)'),
                      ('yyMM', 'YYAA'),
                      ('yyMMdd', 'YYAAGG'),
                      ('dd.MM.yyyy', 'GG.AA.YYYY'),
                    ])
                      ChoiceChip(
                        label: Text(preset.$2, style: const TextStyle(fontSize: 11)),
                        visualDensity: VisualDensity.compact,
                        selected: _part.value == preset.$1,
                        onSelected: (_) => setState(
                          () => _part = _part.copyWith(value: preset.$1),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                LiveTextField(
                  fieldKey: const ValueKey('pe_date'),
                  initialValue: _part.value,
                  decoration: const InputDecoration(
                    labelText: 'Tarih İfadesi',
                    hintText: 'ör. yy, MM, +90d:dd.MM.yyyy',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                  onChanged: (v) =>
                      setState(() => _part = _part.copyWith(value: v.trim())),
                ),
              ] else if (_part.source == ComputedPartSource.counter) ...[
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final cKey in widget.knownCounters)
                      ChoiceChip(
                        label: Text(cKey, style: const TextStyle(fontSize: 11)),
                        visualDensity: VisualDensity.compact,
                        selected: _part.value == cKey,
                        onSelected: (_) =>
                            setState(() => _part = _part.copyWith(value: cKey)),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                LiveTextField(
                  fieldKey: const ValueKey('pe_cnt'),
                  initialValue: _part.value,
                  decoration: const InputDecoration(
                    labelText: 'Sayaç Adı',
                    hintText: 'ör. sira',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                  onChanged: (v) =>
                      setState(() => _part = _part.copyWith(value: v.trim())),
                ),
              ] else ...[
                LiveTextField(
                  fieldKey: const ValueKey('pe_lit'),
                  initialValue: _part.value,
                  decoration: const InputDecoration(
                    labelText: 'Sabit Metin',
                    hintText: 'ör. -, LOT',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                  onChanged: (v) =>
                      setState(() => _part = _part.copyWith(value: v)),
                ),
              ],
              const SizedBox(height: 12),
              DropdownButtonFormField<ComputedPartTransform>(
                key: ValueKey('pe_tr_${_part.transform.name}'),
                initialValue: _part.transform,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Dönüşüm / Parçalama (Opsiyonel)',
                  border: OutlineInputBorder(),
                  isDense: true,
                ),
                items: [
                  for (final t in ComputedPartTransform.values)
                    DropdownMenuItem(
                      value: t,
                      child: Text(
                        computedTransformLabel(t),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                ],
                onChanged: (t) {
                  if (t != null) {
                    setState(() => _part = _part.copyWith(transform: t));
                  }
                },
              ),
              if (_part.transform == ComputedPartTransform.left ||
                  _part.transform == ComputedPartTransform.right ||
                  _part.transform == ComputedPartTransform.padLeft) ...[
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TouchIntStepper(
                        fieldKey: ValueKey('pe_int_${_part.transform.name}'),
                        label: _part.transform == ComputedPartTransform.padLeft
                            ? 'Hane Sayısı'
                            : 'Karakter Sayısı (N)',
                        value: _part.paramInt,
                        min: 1,
                        max: 32,
                        compact: true,
                        onChanged: (v) =>
                            setState(() => _part = _part.copyWith(paramInt: v)),
                      ),
                    ),
                    if (_part.transform == ComputedPartTransform.padLeft) ...[
                      const SizedBox(width: 8),
                      Expanded(
                        child: LiveTextField(
                          fieldKey: const ValueKey('pe_padch'),
                          initialValue: _part.paramText,
                          decoration: const InputDecoration(
                            labelText: 'Doldurma Karakteri',
                            border: OutlineInputBorder(),
                            isDense: true,
                          ),
                          onChanged: (v) => setState(
                            () => _part = _part.copyWith(
                              paramText: v.isEmpty ? '0' : v[0],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ] else if (_part.transform == ComputedPartTransform.slice) ...[
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TouchIntStepper(
                        fieldKey: const ValueKey('pe_sl1'),
                        label: 'Başlangıç',
                        value: _part.paramInt,
                        min: 0,
                        max: 64,
                        compact: true,
                        onChanged: (v) =>
                            setState(() => _part = _part.copyWith(paramInt: v)),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TouchIntStepper(
                        fieldKey: const ValueKey('pe_sl2'),
                        label: 'Uzunluk (0=son)',
                        value: _part.paramInt2,
                        min: 0,
                        max: 64,
                        compact: true,
                        onChanged: (v) => setState(
                          () => _part = _part.copyWith(paramInt2: v),
                        ),
                      ),
                    ),
                  ],
                ),
              ] else if (_part.transform ==
                  ComputedPartTransform.removePrefix) ...[
                const SizedBox(height: 10),
                LiveTextField(
                  fieldKey: const ValueKey('pe_rem'),
                  initialValue: _part.paramText,
                  decoration: const InputDecoration(
                    labelText: 'Silinecek Ön Ek (ör. RM)',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                  onChanged: (v) =>
                      setState(() => _part = _part.copyWith(paramText: v)),
                ),
              ],
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                decoration: BoxDecoration(
                  color: const Color(0xFF38BDF8).withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Row(
                  children: [
                    const Text(
                      'Parça Çıktısı: ',
                      style: TextStyle(fontSize: 12, color: Color(0xFF94A3B8)),
                    ),
                    Text(
                      output.isEmpty ? '(boş)' : output,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF38BDF8),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('İptal'),
        ),
        FilledButton(
          onPressed: _part.value.isEmpty
              ? null
              : () => Navigator.pop(
                  context,
                  _PartDialogResult(
                    part: _part,
                    sampleKey: _part.source == ComputedPartSource.variable
                        ? _part.value.trim()
                        : null,
                    sampleValue: _part.source == ComputedPartSource.variable
                        ? _sampleValue
                        : null,
                  ),
                ),
          child: Text(widget.existing == null ? 'Ekle' : 'Güncelle'),
        ),
      ],
    );
  }
}
