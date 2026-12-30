/// Dedicated Base Templates catalog screen.
///
/// Base Templates define the master label layout (positions, sizes, fonts,
/// barcodes, borders, `{{variable}}` placeholders, and default printer).
/// Products (Variants) inherit layout automatically from their Base Template.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mta_label_domain/mta_label_domain.dart';

import '../../app/providers.dart';
import '../../core/widgets/print_orientation_selector.dart';
import '../../core/widgets/touch_inputs.dart';
import '../designer/designer_controller.dart';
import 'history_fields_picker.dart';
import '../products/products_screen.dart';

class TemplatesScreen extends ConsumerWidget {
  const TemplatesScreen({
    super.key,
    required this.onOpenDesigner,
    required this.onOpenProducts,
  });

  final VoidCallback onOpenDesigner;
  final VoidCallback onOpenProducts;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ws = ref.watch(workspaceProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Base Şablonlar (Tasarım Kalıpları)'),
        actions: [
          FilledButton.icon(
            onPressed: () => _showCreateBaseDialog(context, ref, ws.printers),
            icon: const Icon(Icons.add),
            label: const Text('Yeni Base Şablon'),
          ),
          const SizedBox(width: 12),
        ],
      ),
      body: ws.baseTemplates.isEmpty
          ? const Center(
              child: Text(
                'Henüz Base şablon yok. "Yeni Base Şablon" ile yeni bir şablon oluşturun.',
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: ws.baseTemplates.length,
        itemBuilder: (ctx, i) {
          final base = ws.baseTemplates[i];
          final children = ws.variants
              .where((v) => v.baseTemplateId == base.id)
              .toList(growable: false);
          final defaultPrinter = ws.printers
              .where((p) => p.id == base.defaultPrinterId)
              .firstOrNull;
          final varKeys = extractTemplateVariableKeys(base);

          return Card(
            margin: const EdgeInsets.only(bottom: 14),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.foundation, color: Color(0xFF38BDF8)),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              base.name,
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            Text(
                              '${DotConverter.umToMm(base.media.widthUm).toStringAsFixed(0)}×'
                              '${DotConverter.umToMm(base.media.heightUm).toStringAsFixed(0)} mm'
                              '${base.media.printOrientation != LabelRotation.deg0 ? " • Yön: ${base.media.printOrientation.degrees}°" : ""}  •  '
                              '${base.elements.length} öge  •  '
                              'Varsayılan Yazıcı: ${defaultPrinter?.name ?? "Atanmamış"}',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                      OutlinedButton.icon(
                        onPressed: () => _showEditBaseDialog(
                          context,
                          ref,
                          base,
                          ws.printers,
                        ),
                        icon: const Icon(Icons.tune, size: 18),
                        label: const Text('Ayarlar / Yazıcı'),
                      ),
                      const SizedBox(width: 8),
                      OutlinedButton.icon(
                        onPressed: () async {
                          final created = await showProductVariantDialog(
                            context: context,
                            ref: ref,
                            baseTemplates: ws.baseTemplates,
                            printers: ws.printers,
                            initialBase: base,
                          );
                          if (created != null && context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  '"${variantDisplayTitle(created)}" etiketi "${base.name}" şablonuna bağlandı.',
                                ),
                              ),
                            );
                          }
                        },
                        icon: const Icon(Icons.add_box_outlined, size: 18),
                        label: const Text('Etiket Ekle'),
                      ),
                      const SizedBox(width: 8),
                      FilledButton.icon(
                        onPressed: () {
                          ref
                              .read(designerProvider.notifier)
                              .openDocument(base: base);
                          onOpenDesigner();
                        },
                        icon: const Icon(Icons.design_services, size: 18),
                        label: const Text('Base Tasarla'),
                      ),
                      const SizedBox(width: 4),
                      IconButton(
                        tooltip: 'Şablonu Sil',
                        icon: const Icon(
                          Icons.delete_outline,
                          size: 20,
                          color: Color(0xFFEF4444),
                        ),
                        onPressed: () => _confirmDeleteBase(
                          context,
                          ref,
                          base,
                          children.length,
                        ),
                      ),
                    ],
                  ),
                  if (varKeys.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          'Şablon Değişkenleri:',
                          style: Theme.of(context).textTheme.labelSmall,
                        ),
                        for (final key in varKeys)
                          Chip(
                            label: Text(
                              '{{$key}}',
                              style: const TextStyle(fontSize: 11),
                            ),
                            visualDensity: VisualDensity.compact,
                          ),
                      ],
                    ),
                  ],
                  const Divider(height: 20),
                  Row(
                    children: [
                      const Icon(
                        Icons.inventory_2_outlined,
                        size: 16,
                        color: Color(0xFF10B981),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          children.isEmpty
                              ? 'Bu şablona bağlı etiket yok.'
                              : 'Bağlı Etiketler (${children.length}) — Base kaydedildiğinde yerleşimleri otomatik güncellenir:',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ),
                      if (children.isNotEmpty)
                        TextButton(
                          onPressed: onOpenProducts,
                          child: const Text('Tüm Etiketler →'),
                        ),
                    ],
                  ),
                  if (children.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        for (final v in children)
                          ActionChip(
                            avatar: Icon(
                              v.hasLayoutOverrides ? Icons.tune : Icons.link,
                              size: 15,
                              color: v.hasLayoutOverrides
                                  ? const Color(0xFFF59E0B)
                                  : const Color(0xFF10B981),
                            ),
                            label: Text(variantDisplayTitle(v)),
                            onPressed: () {
                              ref
                                  .read(designerProvider.notifier)
                                  .openDocument(base: base, variant: v);
                              onOpenDesigner();
                            },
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
    );
  }

  Future<void> _showCreateBaseDialog(
    BuildContext context,
    WidgetRef ref,
    List<PrinterProfile> printers,
  ) async {
    final nameCtrl = TextEditingController();
    var wMm = 80.0;
    var hMm = 80.0;
    var orientation = LabelRotation.deg0;
    String? selectedPrinterId = printers.isNotEmpty ? printers.first.id : null;

    final created = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: const Text('Yeni Base Şablon'),
          content: SizedBox(
            width: 420,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Şablon Adı',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TouchNumberStepper(
                        label: 'Genişlik (mm)',
                        value: wMm,
                        step: 1.0,
                        min: 10.0,
                        max: 300.0,
                        decimals: 0,
                        unit: 'mm',
                        compact: true,
                        onChanged: (v) => setState(() => wMm = v),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TouchNumberStepper(
                        label: 'Yükseklik (mm)',
                        value: hMm,
                        step: 1.0,
                        min: 10.0,
                        max: 300.0,
                        decimals: 0,
                        unit: 'mm',
                        compact: true,
                        onChanged: (v) => setState(() => hMm = v),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                PrintOrientationSelector(
                  label: 'Yerleşim (Baskı Yönü)',
                  value: orientation,
                  compact: true,
                  onChanged: (v) => setState(() => orientation = v),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String?>(
                  initialValue: selectedPrinterId,
                  decoration: const InputDecoration(
                    labelText: 'Varsayılan Yazıcı',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                  items: [
                    const DropdownMenuItem(value: null, child: Text('Atanmamış')),
                    for (final p in printers)
                      DropdownMenuItem(value: p.id, child: Text(p.name)),
                  ],
                  onChanged: (v) => setState(() => selectedPrinterId = v),
                ),
              ],
            ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('İptal'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Oluştur'),
            ),
          ],
        ),
      ),
    );

    if (created != true || nameCtrl.text.trim().isEmpty) return;
    final now = DateTime.now().toUtc();
    final base = BaseTemplate(
      id: 'base_${now.microsecondsSinceEpoch}',
      name: nameCtrl.text.trim(),
      defaultPrinterId: selectedPrinterId,
      media: MediaSpec(
        widthUm: DotConverter.mmToUm(wMm),
        heightUm: DotConverter.mmToUm(hMm),
        printOrientation: orientation,
      ),
      elements: const {},
      elementOrder: const [],
      createdAt: now,
      updatedAt: now,
    );
    await ref.read(workspaceProvider.notifier).saveBaseTemplate(base);
  }

  Future<void> _showEditBaseDialog(
    BuildContext context,
    WidgetRef ref,
    BaseTemplate base,
    List<PrinterProfile> printers,
  ) async {
    final nameCtrl = TextEditingController(text: base.name);
    var wMm = DotConverter.umToMm(base.media.widthUm);
    var hMm = DotConverter.umToMm(base.media.heightUm);
    var orientation = base.media.printOrientation;
    var historyFields = List<String>.from(base.historyVisibleFields);
    String? selectedPrinterId = printers.any((p) => p.id == base.defaultPrinterId)
        ? base.defaultPrinterId
        : null;

    final updated = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: Text('Base Şablon Ayarları — ${base.name}'),
          content: SizedBox(
            width: 420,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Şablon Adı',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TouchNumberStepper(
                        label: 'Genişlik (mm)',
                        value: wMm,
                        step: 1.0,
                        min: 10.0,
                        max: 300.0,
                        decimals: 1,
                        unit: 'mm',
                        compact: true,
                        onChanged: (v) => setState(() => wMm = v),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TouchNumberStepper(
                        label: 'Yükseklik (mm)',
                        value: hMm,
                        step: 1.0,
                        min: 10.0,
                        max: 300.0,
                        decimals: 1,
                        unit: 'mm',
                        compact: true,
                        onChanged: (v) => setState(() => hMm = v),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                PrintOrientationSelector(
                  label: 'Yerleşim (Baskı Yönü)',
                  value: orientation,
                  media: base.media,
                  compact: true,
                  onChanged: (v) => setState(() => orientation = v),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String?>(
                  initialValue: selectedPrinterId,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Varsayılan Yazıcı (Base)',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                  items: [
                    const DropdownMenuItem(
                      value: null,
                      child: Text('Atanmamış', overflow: TextOverflow.ellipsis),
                    ),
                    for (final p in printers)
                      DropdownMenuItem(
                        value: p.id,
                        child: Text(
                          '${p.name} [${p.protocolId.toUpperCase()}]',
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                  ],
                  onChanged: (v) => setState(() => selectedPrinterId = v),
                ),
                const Divider(height: 24),
                HistoryFieldsPickerSection(
                  base: base,
                  selectedFields: historyFields,
                  compact: true,
                  onChanged: (next) => setState(() => historyFields = next),
                ),
              ],
            ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('İptal'),
            ),
            FilledButton.icon(
              onPressed: () => Navigator.pop(ctx, true),
              icon: const Icon(Icons.save, size: 18),
              label: const Text('Kaydet'),
            ),
          ],
        ),
      ),
    );

    if (updated != true || nameCtrl.text.trim().isEmpty) return;
    final nextBase = base.copyWith(
      name: nameCtrl.text.trim(),
      defaultPrinterId: selectedPrinterId,
      clearDefaultPrinter: selectedPrinterId == null,
      media: base.media.copyWith(
        widthUm: DotConverter.mmToUm(wMm),
        heightUm: DotConverter.mmToUm(hMm),
        printOrientation: orientation,
      ),
      historyVisibleFields: historyFields,
      updatedAt: DateTime.now().toUtc(),
    );
    await ref.read(workspaceProvider.notifier).saveBaseTemplate(nextBase);
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Base şablon ayarları güncellendi.')),
      );
    }
  }

  Future<void> _confirmDeleteBase(
    BuildContext context,
    WidgetRef ref,
    BaseTemplate base,
    int linkedCount,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.warning_amber_rounded, color: Color(0xFFEF4444)),
            SizedBox(width: 8),
            Text('Base Şablonu Sil'),
          ],
        ),
        content: SizedBox(
          width: 420,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                '"${base.name}" şablonunu silmek istediğinize emin misiniz?',
              ),
              if (linkedCount > 0) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEF4444).withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: const Color(0xFFEF4444).withValues(alpha: 0.7),
                    ),
                  ),
                  child: Text(
                    'DİKKAT: Bu şablona bağlı $linkedCount etiket de '
                    'şablonla birlikte kalıcı olarak silinecektir!',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFFFCA5A5),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('İptal'),
          ),
          FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFFEF4444),
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            icon: const Icon(Icons.delete_outline, size: 18),
            label: Text(
              linkedCount > 0 ? 'Şablonu ve Etiketleri Sil' : 'Şablonu Sil',
            ),
          ),
        ],
      ),
    );

    if (confirmed != true) return;
    await ref.read(workspaceProvider.notifier).deleteBaseTemplate(base.id);
    final remaining = ref.read(workspaceProvider).baseTemplates;
    if (ref.read(designerProvider).baseTemplate.id == base.id &&
        remaining.isNotEmpty) {
      ref.read(designerProvider.notifier).openDocument(base: remaining.first);
    }
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            linkedCount > 0
                ? '"${base.name}" şablonu ve bağlı $linkedCount etiket silindi.'
                : '"${base.name}" şablonu silindi.',
          ),
        ),
      );
    }
  }
}
