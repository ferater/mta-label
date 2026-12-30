/// Dedicated Products (Product Variants) catalog & dynamic variable form editor.
///
/// Each Product binds to a Base Template for layout inheritance and stores
/// product-specific variable values (`product_name`, `gtin`, `skt`, `lot`, `sku`,
/// or any custom `{{variable}}` discovered in its Base Template).
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mta_label_domain/mta_label_domain.dart';

import '../../app/providers.dart';
import '../designer/designer_controller.dart';

const _varEngine = VariableEngine();

/// Extracts all sorted unique `{{variable}}` keys used in [base] (plus any
/// defaults on [base] or existing values on [variant]).
List<String> extractTemplateVariableKeys(
  BaseTemplate base, {
  ProductVariant? variant,
}) {
  final keys = <String>{
    ..._varEngine.extractFieldKeys(
      base.elements.values,
      computedFields: base.computedFields,
    ),
    for (final cf in base.computedFields.values) ...cf.referencedVariableKeys,
    ...base.computedFields.keys,
    ...base.defaultFieldValues.keys,
    ...?variant?.fieldValues.keys,
  };
  final list = keys.toList()..sort();
  return list;
}

/// Human-friendly Turkish label for common template variable keys.
String variableDisplayLabel(String key) => switch (key) {
  'product_name' => 'Ürün Adı ({{product_name}})',
  'sku' => 'Ürün Kodu / SKU ({{sku}})',
  'gtin' => 'GTIN / Barkod ({{gtin}})',
  'lot' => 'Parti / Lot ({{lot}})',
  'lot_no' => 'Lot No ({{lot_no}})',
  'skt' => 'Son Kullanma Tarihi ({{skt}})',
  'raf_omru' => 'Raf Ömrü ({{raf_omru}})',
  'uretim_yili' => 'Üretim Yılı ({{uretim_yili}})',
  'uretim_ayi' => 'Üretim Ayı ({{uretim_ayi}})',
  'urun_kodu' => 'Ürün Kodu ({{urun_kodu}})',
  'sira_no' => 'Sıra No ({{sira_no}})',
  'weight' || 'agirlik' => 'Ağırlık ({{$key}})',
  _ => '{{$key}}',
};

/// Clean display title for a [ProductVariant] (omits SKU prefix if empty).
String variantDisplayTitle(ProductVariant v) =>
    v.sku.trim().isNotEmpty ? '${v.sku} — ${v.name}' : v.name;

/// Shows a create or edit dialog for a [ProductVariant] with dynamic inputs for
/// ONLY the `{{variable}}` fields discovered in its linked [BaseTemplate].
Future<ProductVariant?> showProductVariantDialog({
  required BuildContext context,
  required WidgetRef ref,
  required List<BaseTemplate> baseTemplates,
  required List<PrinterProfile> printers,
  BaseTemplate? initialBase,
  ProductVariant? existingVariant,
}) {
  if (baseTemplates.isEmpty) return Future.value(null);
  return showDialog<ProductVariant>(
    context: context,
    barrierDismissible: false,
    builder: (ctx) => _ProductVariantDialog(
      baseTemplates: baseTemplates,
      printers: printers,
      initialBase: initialBase,
      existingVariant: existingVariant,
    ),
  );
}

class _ProductVariantDialog extends ConsumerStatefulWidget {
  const _ProductVariantDialog({
    required this.baseTemplates,
    required this.printers,
    this.initialBase,
    this.existingVariant,
  });

  final List<BaseTemplate> baseTemplates;
  final List<PrinterProfile> printers;
  final BaseTemplate? initialBase;
  final ProductVariant? existingVariant;

  @override
  ConsumerState<_ProductVariantDialog> createState() =>
      _ProductVariantDialogState();
}

class _ProductVariantDialogState extends ConsumerState<_ProductVariantDialog> {
  late BaseTemplate _selectedBase;
  late final TextEditingController _nameCtrl;
  final Map<String, TextEditingController> _fieldControllers = {};
  String? _printerOverrideId;
  String? _errorText;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final existing = widget.existingVariant;
    _selectedBase =
        widget.initialBase ??
        (existing != null
            ? widget.baseTemplates.firstWhere(
                (b) => b.id == existing.baseTemplateId,
                orElse: () => widget.baseTemplates.first,
              )
            : widget.baseTemplates.first);
    _nameCtrl = TextEditingController(text: existing?.name ?? '');
    _printerOverrideId =
        widget.printers.any((p) => p.id == existing?.defaultPrinterIdOverride)
        ? existing?.defaultPrinterIdOverride
        : null;
    _syncControllersForBase(_selectedBase);
  }

  void _syncControllersForBase(BaseTemplate base) {
    final keys = extractTemplateVariableKeys(
      base,
      variant: widget.existingVariant,
    );
    for (final k in keys) {
      _fieldControllers.putIfAbsent(
        k,
        () => TextEditingController(
          text: widget.existingVariant?.fieldValues[k] ?? '',
        ),
      );
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    for (final c in _fieldControllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    final name = _nameCtrl.text.trim();
    if (name.isEmpty) {
      setState(() => _errorText = 'Etiket adı zorunludur.');
      return;
    }

    setState(() {
      _errorText = null;
      _isSaving = true;
    });

    try {
      final existing = widget.existingVariant;
      final keys = extractTemplateVariableKeys(
        _selectedBase,
        variant: existing,
      );
      final nextFields = <String, String>{};
      for (final k in keys) {
        final val = _fieldControllers[k]?.text.trim() ?? '';
        if (val.isNotEmpty) {
          nextFields[k] = val;
        }
      }

      // SKU is derived ONLY if the template actually defines {{sku}} (or existing had one)
      final derivedSku =
          nextFields['sku'] ?? existing?.sku ?? '';

      final now = DateTime.now().toUtc();
      final variant = existing == null
          ? ProductVariant(
              id: 'var_${now.microsecondsSinceEpoch}',
              baseTemplateId: _selectedBase.id,
              sku: derivedSku,
              name: name,
              defaultPrinterIdOverride: _printerOverrideId,
              fieldValues: nextFields,
              createdAt: now,
              updatedAt: now,
            )
          : existing.copyWith(
              sku: derivedSku,
              name: name,
              defaultPrinterIdOverride: _printerOverrideId,
              clearDefaultPrinterOverride: _printerOverrideId == null,
              fieldValues: nextFields,
              updatedAt: now,
            );

      final saved = await ref
          .read(workspaceProvider.notifier)
          .saveVariant(variant);
      if (mounted) {
        Navigator.pop(context, saved);
      }
    } on Object catch (err) {
      if (mounted) {
        setState(() {
          _isSaving = false;
          _errorText = 'Kaydedilemedi: $err';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final existing = widget.existingVariant;
    final keys = extractTemplateVariableKeys(_selectedBase, variant: existing);

    return AlertDialog(
      title: Text(
        existing == null
            ? 'Yeni Etiket Ekle'
            : 'Etiket Verilerini Düzenle — ${variantDisplayTitle(existing)}',
      ),
      content: SizedBox(
        width: 460,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              DropdownButtonFormField<String>(
                key: ValueKey('dlg_base_${_selectedBase.id}'),
                initialValue: _selectedBase.id,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Bağlı Base Şablon (Yerleşim Kaynağı)',
                  border: OutlineInputBorder(),
                  isDense: true,
                ),
                items: [
                  for (final b in widget.baseTemplates)
                    DropdownMenuItem(
                      value: b.id,
                      child: Text(b.name, overflow: TextOverflow.ellipsis),
                    ),
                ],
                onChanged: existing != null || _isSaving
                    ? null
                    : (id) {
                        if (id == null) return;
                        final nextBase = widget.baseTemplates.firstWhere(
                          (b) => b.id == id,
                        );
                        setState(() {
                          _selectedBase = nextBase;
                          _syncControllersForBase(nextBase);
                        });
                      },
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _nameCtrl,
                enabled: !_isSaving,
                autofocus: existing == null,
                decoration: InputDecoration(
                  labelText: 'Etiket Adı *',
                  hintText: 'Örn: Çiğ Köfte 500g',
                  border: const OutlineInputBorder(),
                  isDense: true,
                  errorText: _errorText,
                ),
                onChanged: (v) {
                  if (_errorText != null && v.trim().isNotEmpty) {
                    setState(() => _errorText = null);
                  }
                },
                onSubmitted: (_) => _submit(),
              ),
              if (widget.printers.isNotEmpty) ...[
                const SizedBox(height: 10),
                DropdownButtonFormField<String?>(
                  initialValue: _printerOverrideId,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Etikete Özel Yazıcı (Opsiyonel)',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                  items: [
                    const DropdownMenuItem(
                      value: null,
                      child: Text(
                        'Base Şablon Varsayılanını Kullan',
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    for (final p in widget.printers)
                      DropdownMenuItem(
                        value: p.id,
                        child: Text(p.name, overflow: TextOverflow.ellipsis),
                      ),
                  ],
                  onChanged: _isSaving
                      ? null
                      : (v) => setState(() => _printerOverrideId = v),
                ),
              ],
              if (keys.isNotEmpty) ...[
                const Divider(height: 22),
                Row(
                  children: [
                    const Icon(
                      Icons.data_object,
                      size: 16,
                      color: Color(0xFF10B981),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'Şablondaki Değişkenler (${keys.length})',
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                for (final key in keys)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: TextField(
                      controller: _fieldControllers[key],
                      enabled: !_isSaving,
                      onChanged: _selectedBase.computedFields.isNotEmpty
                          ? (_) => setState(() {})
                          : null,
                      decoration: InputDecoration(
                        labelText: _selectedBase.computedFields.containsKey(key)
                            ? '${variableDisplayLabel(key)} (Otomatik)'
                            : variableDisplayLabel(key),
                        hintText: _selectedBase.computedFields.containsKey(key)
                            ? 'Otomatik: ${_varEngine.evaluateComputedField(_selectedBase.computedFields[key]!, fields: {
                                ..._selectedBase.defaultFieldValues,
                                for (final e in _fieldControllers.entries)
                                  if (e.value.text.trim().isNotEmpty)
                                    e.key: e.value.text.trim(),
                              }, counterValues: {
                                for (final c in _selectedBase.counterDefaults.entries)
                                  c.key: c.value.formatValue(c.value.startValue),
                              })}'
                            : ((_selectedBase.defaultFieldValues[key] ?? '')
                                      .isNotEmpty
                                  ? 'Base varsayılan: ${_selectedBase.defaultFieldValues[key]}'
                                  : null),
                        border: const OutlineInputBorder(),
                        isDense: true,
                      ),
                    ),
                  ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isSaving ? null : () => Navigator.pop(context),
          child: const Text('İptal'),
        ),
        FilledButton.icon(
          onPressed: _isSaving ? null : _submit,
          icon: _isSaving
              ? const SizedBox(
                  width: 14,
                  height: 14,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.save, size: 18),
          label: Text(existing == null ? 'Etiketi Oluştur' : 'Kaydet'),
        ),
      ],
    );
  }
}

class ProductsScreen extends ConsumerStatefulWidget {
  const ProductsScreen({super.key, required this.onOpenDesigner});

  final VoidCallback onOpenDesigner;

  @override
  ConsumerState<ProductsScreen> createState() => _ProductsScreenState();
}

class _ProductsScreenState extends ConsumerState<ProductsScreen> {
  String? _filterBaseId;
  String _searchQuery = '';

  @override
  Widget build(BuildContext context) {
    final ws = ref.watch(workspaceProvider);
    final baseById = {for (final b in ws.baseTemplates) b.id: b};
    final query = _searchQuery.trim().toLowerCase();

    final filtered = ws.variants
        .where((v) {
          if (_filterBaseId != null && v.baseTemplateId != _filterBaseId) {
            return false;
          }
          if (query.isEmpty) return true;
          if (v.sku.toLowerCase().contains(query) ||
              v.name.toLowerCase().contains(query)) {
            return true;
          }
          return v.fieldValues.values.any(
            (val) => val.toLowerCase().contains(query),
          );
        })
        .toList(growable: false);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Etiketler'),
        actions: [
          FilledButton.icon(
            onPressed: ws.baseTemplates.isEmpty
                ? null
                : () async {
                    final created = await showProductVariantDialog(
                      context: context,
                      ref: ref,
                      baseTemplates: ws.baseTemplates,
                      printers: ws.printers,
                      initialBase: _filterBaseId != null
                          ? baseById[_filterBaseId]
                          : null,
                    );
                    if (created != null && context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            '"${variantDisplayTitle(created)}" etiketi oluşturuldu.',
                          ),
                        ),
                      );
                    }
                  },
            icon: const Icon(Icons.add),
            label: const Text('Yeni Etiket Ekle'),
          ),
          const SizedBox(width: 12),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Row(
              children: [
                Expanded(
                  flex: 2,
                  child: TextField(
                    decoration: const InputDecoration(
                      prefixIcon: Icon(Icons.search, size: 19),
                      hintText: 'Etiket adı, SKU, GTIN veya lot ile ara...',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                    onChanged: (v) => setState(() => _searchQuery = v),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: DropdownButtonFormField<String?>(
                    initialValue: _filterBaseId,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Base Şablon Filtresi',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                    items: [
                      const DropdownMenuItem(
                        value: null,
                        child: Text(
                          'Tüm Base Şablonlar',
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      for (final b in ws.baseTemplates)
                        DropdownMenuItem(
                          value: b.id,
                          child: Text(b.name, overflow: TextOverflow.ellipsis),
                        ),
                    ],
                    onChanged: (v) => setState(() => _filterBaseId = v),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: filtered.isEmpty
                ? Center(
                    child: Text(
                      ws.variants.isEmpty
                          ? 'Henüz etiket eklenmedi. "Yeni Etiket Ekle" ile bir Base şablona etiket bağlayın.'
                          : 'Arama kriterine uyan etiket bulunamadı.',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 6, 16, 16),
                    itemCount: filtered.length,
                    itemBuilder: (ctx, i) {
                      final v = filtered[i];
                      final base = baseById[v.baseTemplateId];
                      return Card(
                        margin: const EdgeInsets.only(bottom: 12),
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  const Icon(
                                    Icons.inventory_2_outlined,
                                    color: Color(0xFF10B981),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Wrap(
                                      spacing: 8,
                                      runSpacing: 4,
                                      crossAxisAlignment:
                                          WrapCrossAlignment.center,
                                      children: [
                                        Text(
                                          v.name,
                                          style: Theme.of(
                                            context,
                                          ).textTheme.titleMedium,
                                        ),
                                        if (v.sku.trim().isNotEmpty)
                                          Chip(
                                            label: Text(
                                              v.sku,
                                              style: const TextStyle(
                                                fontSize: 11,
                                              ),
                                            ),
                                            visualDensity:
                                                VisualDensity.compact,
                                          ),
                                        if (base != null)
                                          Chip(
                                            avatar: const Icon(
                                              Icons.foundation,
                                              size: 14,
                                            ),
                                            label: Text(
                                              'Şablon: ${base.name}',
                                              style: const TextStyle(
                                                fontSize: 11,
                                              ),
                                            ),
                                            visualDensity:
                                                VisualDensity.compact,
                                          ),
                                        Chip(
                                          avatar: Icon(
                                            v.hasLayoutOverrides
                                                ? Icons.tune
                                                : Icons.link,
                                            size: 14,
                                            color: v.hasLayoutOverrides
                                                ? const Color(0xFFF59E0B)
                                                : const Color(0xFF10B981),
                                          ),
                                          label: Text(
                                            v.hasLayoutOverrides
                                                ? 'Özel yerleşim (${v.overrides.length})'
                                                : 'Base yerleşimini takip ediyor',
                                            style: const TextStyle(
                                              fontSize: 11,
                                            ),
                                          ),
                                          visualDensity: VisualDensity.compact,
                                        ),
                                      ],
                                    ),
                                  ),
                                  OutlinedButton.icon(
                                    onPressed: base == null
                                        ? null
                                        : () async {
                                            final updated =
                                                await showProductVariantDialog(
                                                  context: context,
                                                  ref: ref,
                                                  baseTemplates:
                                                      ws.baseTemplates,
                                                  printers: ws.printers,
                                                  initialBase: base,
                                                  existingVariant: v,
                                                );
                                            if (updated != null &&
                                                context.mounted) {
                                              ScaffoldMessenger.of(
                                                context,
                                              ).showSnackBar(
                                                SnackBar(
                                                  content: Text(
                                                    '"${variantDisplayTitle(updated)}" etiket verileri kaydedildi.',
                                                  ),
                                                ),
                                              );
                                            }
                                          },
                                    icon: const Icon(Icons.edit_note, size: 18),
                                    label: const Text('Verileri Düzenle'),
                                  ),
                                  const SizedBox(width: 8),
                                  FilledButton.tonalIcon(
                                    onPressed: base == null
                                        ? null
                                        : () {
                                            ref
                                                .read(designerProvider.notifier)
                                                .openDocument(
                                                  base: base,
                                                  variant: v,
                                                );
                                            widget.onOpenDesigner();
                                          },
                                    icon: const Icon(
                                      Icons.visibility_outlined,
                                      size: 18,
                                    ),
                                    label: const Text('Etiketi Aç'),
                                  ),
                                  const SizedBox(width: 4),
                                  IconButton(
                                    tooltip: 'Etiketi Sil',
                                    icon: const Icon(
                                      Icons.delete_outline,
                                      size: 20,
                                    ),
                                    onPressed: () =>
                                        _confirmDeleteProduct(context, v),
                                  ),
                                ],
                              ),
                              if (v.fieldValues.isNotEmpty) ...[
                                const SizedBox(height: 10),
                                Wrap(
                                  spacing: 6,
                                  runSpacing: 6,
                                  children: [
                                    for (final entry in v.fieldValues.entries)
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                          vertical: 4,
                                        ),
                                        decoration: BoxDecoration(
                                          color: Theme.of(context)
                                              .colorScheme
                                              .surfaceContainerHighest,
                                          borderRadius: BorderRadius.circular(
                                            6,
                                          ),
                                        ),
                                        child: Text(
                                          '${entry.key}: ${entry.value}',
                                          style: const TextStyle(fontSize: 12),
                                        ),
                                      ),
                                  ],
                                ),
                              ],
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmDeleteProduct(
    BuildContext context,
    ProductVariant variant,
  ) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Etiketi Sil'),
        content: Text(
          '"${variantDisplayTitle(variant)}" etiketini silmek istediğinize emin misiniz?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('İptal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Sil'),
          ),
        ],
      ),
    );
    if (ok == true) {
      await ref.read(workspaceProvider.notifier).deleteVariant(variant.id);
    }
  }
}
