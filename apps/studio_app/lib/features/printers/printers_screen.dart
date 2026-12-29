/// Printer management screen (Add/Edit/Delete, ALX 924 & GA-2408T presets, Live Status).
library;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mta_label_domain/mta_label_domain.dart';

import '../../app/providers.dart';

class PrintersScreen extends ConsumerWidget {
  const PrintersScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ws = ref.watch(workspaceProvider);
    final ctrl = ref.read(workspaceProvider.notifier);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Yazıcı Yönetimi (Sürücüsüz TCP 9100)'),
        actions: [
          OutlinedButton.icon(
            onPressed: () => _showPrinterForm(
              context,
              ref,
              initial: PrinterProfile.alx924Preset(
                id: 'printer_${DateTime.now().microsecondsSinceEpoch}',
                name: 'Novexx ALX 924',
                host: '192.168.1.40',
              ),
            ),
            icon: const Icon(Icons.precision_manufacturing, size: 18),
            label: const Text('+ ALX 924'),
          ),
          const SizedBox(width: 8),
          OutlinedButton.icon(
            onPressed: () => _showPrinterForm(
              context,
              ref,
              initial: PrinterProfile.gainschaGa2408tPreset(
                id: 'printer_${DateTime.now().microsecondsSinceEpoch}',
                name: 'Gainscha GA-2408T',
                host: '192.168.1.41',
              ),
            ),
            icon: const Icon(Icons.print_outlined, size: 18),
            label: const Text('+ GA-2408T'),
          ),
          const SizedBox(width: 8),
          FilledButton.icon(
            onPressed: () => _showPrinterForm(context, ref),
            icon: const Icon(Icons.add),
            label: const Text('Özel Yazıcı'),
          ),
          const SizedBox(width: 12),
        ],
      ),
      body: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: ws.printers.length,
        itemBuilder: (ctx, i) {
          final p = ws.printers[i];
          final status = ws.printerStatuses[p.id];
          return Card(
            margin: const EdgeInsets.only(bottom: 12),
            child: ListTile(
              leading: const CircleAvatar(child: Icon(Icons.print)),
              title: Text('${p.name} (${p.model})'),
              subtitle: Text(
                '${p.host}:${p.port}  •  ${p.protocolId.toUpperCase()}  •  '
                '${p.dpi} DPI  •  Türkçe Mod: ${p.textRenderMode.name}',
              ),
              trailing: Wrap(
                spacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  if (status != null)
                    Chip(
                      label: Text(status.state.name),
                      backgroundColor: status.state == PrinterHealthState.ready
                          ? Colors.green.withValues(alpha: 0.2)
                          : Colors.orange.withValues(alpha: 0.2),
                    ),
                  IconButton(
                    tooltip: 'Bağlantıyı Test Et',
                    icon: const Icon(Icons.network_check),
                    onPressed: () async {
                      final msg = await ctrl.testPrinterConnection(p);
                      if (context.mounted) {
                        ScaffoldMessenger.of(
                          context,
                        ).showSnackBar(SnackBar(content: Text(msg)));
                      }
                    },
                  ),
                  IconButton(
                    tooltip: 'Canlı Durum Sorgula',
                    icon: const Icon(Icons.monitor_heart_outlined),
                    onPressed: () => ctrl.queryPrinterStatus(p.id),
                  ),
                  IconButton(
                    tooltip: 'Düzenle',
                    icon: const Icon(Icons.edit_outlined),
                    onPressed: () => _showPrinterForm(context, ref, initial: p),
                  ),
                  IconButton(
                    tooltip: 'Sil',
                    icon: const Icon(Icons.delete_outline),
                    onPressed: () => ctrl.deletePrinter(p.id),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Future<void> _showPrinterForm(
    BuildContext context,
    WidgetRef ref, {
    PrinterProfile? initial,
  }) async {
    final nameCtrl = TextEditingController(text: initial?.name ?? '');
    final modelCtrl = TextEditingController(text: initial?.model ?? '');
    final hostCtrl = TextEditingController(text: initial?.host ?? '192.168.1.');
    final portCtrl = TextEditingController(
      text: (initial?.port ?? 9100).toString(),
    );
    final dpiCtrl = TextEditingController(
      text: (initial?.dpi ?? 203).toString(),
    );
    var protocol = initial?.protocolId ?? KnownProtocols.zpl;
    var textMode = initial?.textRenderMode ?? TextRenderMode.smartHybrid;

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: Text(initial == null ? 'Yazıcı Ekle' : 'Yazıcı Düzenle'),
          content: SizedBox(
            width: 420,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: nameCtrl,
                    decoration: const InputDecoration(labelText: 'Yazıcı Adı'),
                  ),
                  TextField(
                    controller: modelCtrl,
                    decoration: const InputDecoration(labelText: 'Model'),
                  ),
                  Row(
                    children: [
                      Expanded(
                        flex: 3,
                        child: TextField(
                          controller: hostCtrl,
                          decoration: const InputDecoration(
                            labelText: 'IP / Host',
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          controller: portCtrl,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(labelText: 'Port'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          initialValue: protocol,
                          decoration: const InputDecoration(
                            labelText: 'Komut Dili',
                          ),
                          items: const [
                            DropdownMenuItem(
                              value: KnownProtocols.easyplug,
                              child: Text('Easy Plug (ALX 924)'),
                            ),
                            DropdownMenuItem(
                              value: KnownProtocols.tspl,
                              child: Text('TSPL2 (GA-2408T)'),
                            ),
                            DropdownMenuItem(
                              value: KnownProtocols.zpl,
                              child: Text('ZPL II'),
                            ),
                            DropdownMenuItem(
                              value: KnownProtocols.pdf,
                              child: Text('PDF / A4'),
                            ),
                          ],
                          onChanged: (v) {
                            if (v != null) setState(() => protocol = v);
                          },
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          controller: dpiCtrl,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(labelText: 'DPI'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<TextRenderMode>(
                    initialValue: textMode,
                    decoration: const InputDecoration(
                      labelText: 'Türkçe Karakter Stratejisi',
                    ),
                    items: const [
                      DropdownMenuItem(
                        value: TextRenderMode.smartHybrid,
                        child: Text('Akıllı Hibrit (Önerilen)'),
                      ),
                      DropdownMenuItem(
                        value: TextRenderMode.native,
                        child: Text('Saf Yerel Yazıcı Fontu'),
                      ),
                      DropdownMenuItem(
                        value: TextRenderMode.fullRaster,
                        child: Text('Tam 1-Bit Raster'),
                      ),
                    ],
                    onChanged: (v) {
                      if (v != null) setState(() => textMode = v);
                    },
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
              child: const Text('Kaydet'),
            ),
          ],
        ),
      ),
    );

    if (saved != true || nameCtrl.text.trim().isEmpty) return;
    final profile = PrinterProfile(
      id: initial?.id ?? 'printer_${DateTime.now().microsecondsSinceEpoch}',
      name: nameCtrl.text.trim(),
      model: modelCtrl.text.trim(),
      protocolId: protocol,
      host: hostCtrl.text.trim(),
      port: int.tryParse(portCtrl.text) ?? 9100,
      dpi: int.tryParse(dpiCtrl.text) ?? 203,
      maxWidthUm: initial?.maxWidthUm ?? 104000,
      textRenderMode: textMode,
      updatedAt: DateTime.now().toUtc(),
    );
    await ref.read(workspaceProvider.notifier).savePrinter(profile);
  }
}
