/// Print Center screen with Base default printer + runtime printer override & batch data.
library;

import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mta_label_domain/mta_label_domain.dart';

import '../../app/providers.dart';
import '../../core/printing/direct_tcp.dart';
import '../../core/widgets/print_orientation_selector.dart';
import '../../core/widgets/touch_inputs.dart';
import '../products/products_screen.dart';
import 'print_prompt_panel.dart';

class PrintCenterScreen extends ConsumerStatefulWidget {
  const PrintCenterScreen({super.key});

  @override
  ConsumerState<PrintCenterScreen> createState() => _PrintCenterScreenState();
}

class _PrintCenterScreenState extends ConsumerState<PrintCenterScreen> {
  String? _baseId;
  String? _variantId;
  String? _runtimePrinterOverrideId;
  LabelRotation? _runtimeOrientationOverride;
  CounterScope _counterScope = CounterScope.variant;
  int _copies = 1;
  Map<String, String> _promptFieldOverrides = const {};
  Map<String, int> _counterStartOverrides = const {};
  bool _persistCounterOverrides = true;
  List<Map<String, String>> _batchRows = const [];
  bool _isPrinting = false;

  @override
  Widget build(BuildContext context) {
    final ws = ref.watch(workspaceProvider);
    final isServerOnline = ref.watch(serverConnectedProvider);

    if (ws.baseTemplates.isEmpty) {
      return const Center(child: Text('Henüz Base şablon yok.'));
    }

    final base = ws.baseTemplates.firstWhere(
      (b) => b.id == _baseId,
      orElse: () => ws.baseTemplates.first,
    );
    final variants = ws.variants
        .where((v) => v.baseTemplateId == base.id)
        .toList(growable: false);
    final variant = _variantId != null
        ? variants.where((v) => v.id == _variantId).firstOrNull
        : null;

    const resolver = TemplateInheritanceResolver();
    const varEngine = VariableEngine();
    final effective = resolver.resolve(base, variant);
    final hasPromptOrCounters =
        varEngine
            .extractPromptFieldKeys(
              effective.elements,
              computedFields: base.computedFields,
            )
            .isNotEmpty ||
        varEngine
            .extractCounterKeys(
              effective.elements,
              printableOnly: true,
              computedFields: base.computedFields,
            )
            .isNotEmpty;
    final copies = _copies;
    final resolvedPrinterId = resolver.resolveTargetPrinterId(
      base: base,
      variant: variant,
      runtimePrinterIdOverride: _runtimePrinterOverrideId,
    );
    final targetPrinter = ws.printers
        .where((p) => p.id == resolvedPrinterId)
        .firstOrNull ??
        ws.printers.firstOrNull;

    return Scaffold(
      appBar: AppBar(title: const Text('Yazdırma Merkezi')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '1. Şablon & Etiket Seçimi',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    key: ValueKey('base_${base.id}'),
                    initialValue: base.id,
                    decoration: const InputDecoration(
                      labelText: 'Base Şablon',
                      border: OutlineInputBorder(),
                    ),
                    items: [
                      for (final b in ws.baseTemplates)
                        DropdownMenuItem(value: b.id, child: Text(b.name)),
                    ],
                    onChanged: (val) => setState(() {
                      _baseId = val;
                      _variantId = null;
                      _runtimePrinterOverrideId = null;
                      _runtimeOrientationOverride = null;
                      _promptFieldOverrides = const {};
                      _counterStartOverrides = const {};
                    }),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String?>(
                    key: ValueKey('var_${base.id}_$_variantId'),
                    initialValue: variant?.id,
                    decoration: const InputDecoration(
                      labelText: 'Etiket (Opsiyonel)',
                      border: OutlineInputBorder(),
                    ),
                    items: [
                      const DropdownMenuItem(
                        value: null,
                        child: Text('Sadece Base Şablonu Yazdır'),
                      ),
                      for (final v in variants)
                        DropdownMenuItem(
                          value: v.id,
                          child: Text(variantDisplayTitle(v)),
                        ),
                    ],
                    onChanged: (val) => setState(() {
                      _variantId = val;
                      _promptFieldOverrides = const {};
                      _counterStartOverrides = const {};
                    }),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '2. Hedef Yazıcı & Adet (Anlık Değiştirilebilir)',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String?>(
                    key: ValueKey('pr_${targetPrinter?.id}'),
                    initialValue: targetPrinter?.id,
                    decoration: InputDecoration(
                      labelText: _runtimePrinterOverrideId == null
                          ? 'Hedef Yazıcı (Base Varsayılanı)'
                          : 'Hedef Yazıcı (Anlık Değiştirildi)',
                      border: const OutlineInputBorder(),
                    ),
                    items: [
                      for (final p in ws.printers)
                        DropdownMenuItem(
                          value: p.id,
                          child: Text(
                            '${p.name} [${p.protocolId.toUpperCase()} • ${p.dpi} DPI • ${p.host}:${p.port}]',
                          ),
                        ),
                    ],
                    onChanged: (val) =>
                        setState(() => _runtimePrinterOverrideId = val),
                  ),
                  const SizedBox(height: 14),
                  TouchIntStepper(
                    label: 'Kopya Adedi',
                    value: _copies,
                    min: 1,
                    max: 100000,
                    presets: const [
                      TouchNumberPreset(1),
                      TouchNumberPreset(5),
                      TouchNumberPreset(10),
                      TouchNumberPreset(50),
                    ],
                    onChanged: (v) => setState(() => _copies = v),
                  ),
                  const SizedBox(height: 14),
                  PrintOrientationSelector(
                    label: _runtimeOrientationOverride == null
                        ? 'Yerleşim / Baskı Yönü (Şablon Varsayılanı)'
                        : 'Yerleşim / Baskı Yönü (Anlık Değiştirildi)',
                    value:
                        _runtimeOrientationOverride ??
                        base.media.printOrientation,
                    media: base.media,
                    onChanged: (rot) => setState(
                      () => _runtimeOrientationOverride =
                          rot == base.media.printOrientation ? null : rot,
                    ),
                  ),
                  const SizedBox(height: 14),
                  TouchSegmentedTabs<CounterScope>(
                    label: 'Seri Sayaç Kapsamı',
                    value: _counterScope,
                    options: const [
                      TouchTabOption(
                        value: CounterScope.variant,
                        label: 'Etikete Özel',
                      ),
                      TouchTabOption(
                        value: CounterScope.base,
                        label: 'Base Şablon',
                      ),
                      TouchTabOption(
                        value: CounterScope.global,
                        label: 'Global',
                      ),
                    ],
                    onChanged: (v) => setState(() {
                      _counterScope = v;
                      _counterStartOverrides = const {};
                    }),
                  ),
                ],
              ),
            ),
          ),
          if (hasPromptOrCounters) ...[
            const SizedBox(height: 14),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: PrintPromptPanel(
                  effective: effective,
                  counterScope: _counterScope,
                  serverCounters: ws.counters,
                  copies: copies,
                  fieldOverrides: _promptFieldOverrides,
                  counterStartOverrides: _counterStartOverrides,
                  persistCounterOverrides: _persistCounterOverrides,
                  onFieldChanged: (k, v) => setState(() {
                    _promptFieldOverrides = {..._promptFieldOverrides, k: v};
                  }),
                  onCounterStartChanged: (k, startVal) => setState(() {
                    final next = Map<String, int>.from(_counterStartOverrides);
                    if (startVal == null) {
                      next.remove(k);
                    } else {
                      next[k] = startVal;
                    }
                    _counterStartOverrides = next;
                  }),
                  onPersistChanged: (v) =>
                      setState(() => _persistCounterOverrides = v),
                ),
              ),
            ),
          ],
          const SizedBox(height: 14),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          '3. Toplu Veri Bağlama (CSV / Excel .xlsx / JSON)',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                      ),
                      OutlinedButton.icon(
                        onPressed: _pickBatchFile,
                        icon: const Icon(Icons.upload_file),
                        label: const Text('Dosya Yükle'),
                      ),
                    ],
                  ),
                  if (_batchRows.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text(
                      '${_batchRows.length} satır yüklendi. Yazdır dendiğinde her satır sırayla basılır.',
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 18),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              FilledButton.icon(
                onPressed: _isPrinting || targetPrinter == null
                    ? null
                    : () => _runPrint(
                        base: base,
                        variant: variant,
                        printer: targetPrinter,
                      ),
                icon: const Icon(Icons.print),
                label: Text(
                  isServerOnline
                      ? 'Yazdır (Sunucu Print Bridge TCP 9100)'
                      : (supportsDirectTcp9100
                            ? 'Yazdır (Direkt TCP 9100)'
                            : 'Derle & İndir (Sunucu Çevrimdışı)'),
                ),
              ),
              OutlinedButton.icon(
                onPressed: _isPrinting || targetPrinter == null
                    ? null
                    : () => _runPrint(
                        base: base,
                        variant: variant,
                        printer: targetPrinter,
                        exportAsFileOnly: true,
                        protocolOverride: KnownProtocols.pdf,
                      ),
                icon: const Icon(Icons.picture_as_pdf),
                label: const Text('PDF İndir'),
              ),
              OutlinedButton.icon(
                onPressed: _isPrinting || targetPrinter == null
                    ? null
                    : () => _runPrint(
                        base: base,
                        variant: variant,
                        printer: targetPrinter,
                        exportAsFileOnly: true,
                      ),
                icon: const Icon(Icons.code),
                label: Text(
                  'Ham Komut İndir (${targetPrinter?.protocolId.toUpperCase() ?? "ZPL"})',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _pickBatchFile() async {
    final result = await FilePicker.platform.pickFiles(
      withData: true,
      type: FileType.custom,
      allowedExtensions: const ['csv', 'xlsx', 'json'],
    );
    if (result == null || result.files.isEmpty) return;
    final file = result.files.first;
    final bytes = file.bytes;
    if (bytes == null) return;
    final ext = (file.extension ?? 'csv').toLowerCase();
    final adapter = ref.read(dataSourceRegistryProvider).find(ext);
    if (adapter == null) return;
    final parsed = await adapter.parseBytes(bytes);
    setState(() => _batchRows = parsed.rows);
  }

  Future<void> _runPrint({
    required BaseTemplate base,
    required ProductVariant? variant,
    required PrinterProfile printer,
    bool exportAsFileOnly = false,
    String? protocolOverride,
  }) async {
    setState(() => _isPrinting = true);
    try {
      const resolver = TemplateInheritanceResolver();
      const varEngine = VariableEngine();
      final effective = resolver.resolve(base, variant);
      final counterKeys = varEngine.extractCounterKeys(
        effective.elements,
        printableOnly: true,
        computedFields: base.computedFields,
      );
      final scopes = {for (final k in counterKeys) k: _counterScope};
      final copies = _copies;
      final rows = _batchRows.isEmpty ? [const <String, String>{}] : _batchRows;
      var lastMsg = '';
      for (var i = 0; i < rows.length; i++) {
        final mergedRow = <String, String>{
          ..._promptFieldOverrides,
          ...rows[i],
        };
        lastMsg = await ref.read(workspaceProvider.notifier).executePrint(
              base: base,
              variant: variant,
              targetPrinter: printer,
              copies: copies,
              runtimeData: mergedRow,
              counterScopes: scopes,
              counterStartOverrides: i == 0 ? _counterStartOverrides : const {},
              persistCounterOverrides: _persistCounterOverrides,
              exportAsFileOnly: exportAsFileOnly,
              protocolOverride: protocolOverride,
              printOrientationOverride: _runtimeOrientationOverride,
            );
      }
      if (mounted) {
        if (!exportAsFileOnly && _persistCounterOverrides) {
          setState(() => _counterStartOverrides = const {});
        }
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(lastMsg)));
      }
    } on Object catch (err) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Hata: $err')));
      }
    } finally {
      if (mounted) setState(() => _isPrinting = false);
    }
  }
}
