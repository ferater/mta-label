/// Print History & Audit Log screen with dynamic per-template columns,
/// master-detail snapshot viewer, live search, CSV export, and counter-aware reprint.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mta_api_contracts/mta_api_contracts.dart';
import 'package:mta_label_domain/mta_label_domain.dart';

import '../../app/providers.dart';
import '../../core/export/file_exporter.dart';
import 'print_history_csv.dart';

class PrintHistoryScreen extends ConsumerStatefulWidget {
  const PrintHistoryScreen({super.key});

  @override
  ConsumerState<PrintHistoryScreen> createState() => _PrintHistoryScreenState();
}

class _PrintHistoryScreenState extends ConsumerState<PrintHistoryScreen> {
  final TextEditingController _searchCtrl = TextEditingController();
  final ScrollController _horizontalScrollCtrl = ScrollController();
  String? _baseFilterId;
  PrintJobStatus? _statusFilter;
  String? _selectedJobId;
  final Set<String> _reprintingIds = <String>{};

  @override
  void dispose() {
    _searchCtrl.dispose();
    _horizontalScrollCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ws = ref.watch(workspaceProvider);
    final baseById = {for (final b in ws.baseTemplates) b.id: b};
    final variantById = {for (final v in ws.variants) v.id: v};
    final activeBaseFilterId =
        _baseFilterId != null && baseById.containsKey(_baseFilterId)
        ? _baseFilterId
        : null;
    final selectedBase = activeBaseFilterId != null
        ? baseById[activeBaseFilterId]
        : null;

    final jobs = filterPrintJobs(
      jobs: ws.printJobs,
      baseById: baseById,
      variantById: variantById,
      baseTemplateIdFilter: activeBaseFilterId,
      statusFilter: _statusFilter,
      searchQuery: _searchCtrl.text,
    );

    final selectedJob = _selectedJobId == null
        ? null
        : jobs.where((j) => j.id == _selectedJobId).firstOrNull;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Yazdırma Geçmişi'),
        actions: [
          FilledButton.tonalIcon(
            onPressed: jobs.isEmpty
                ? null
                : () => _exportCsv(
                    jobs: jobs,
                    baseById: baseById,
                    variantById: variantById,
                    selectedBase: selectedBase,
                  ),
            icon: const Icon(Icons.download, size: 18),
            label: const Text('CSV İndir'),
          ),
          const SizedBox(width: 6),
          IconButton(
            tooltip: 'Yenile',
            onPressed: () => ref.read(workspaceProvider.notifier).refreshAll(),
            icon: const Icon(Icons.refresh),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final isWide = constraints.maxWidth >= 980;
          return Column(
            children: [
              _buildFilterBar(
                context,
                baseTemplates: ws.baseTemplates,
                activeBaseFilterId: activeBaseFilterId,
                totalCount: jobs.length,
              ),
              if (selectedBase != null &&
                  selectedBase.historyVisibleFields.isEmpty)
                _buildNoPinnedFieldsBanner(context, selectedBase),
              const Divider(height: 1),
              Expanded(
                child: jobs.isEmpty
                    ? Center(
                        child: Text(
                          ws.printJobs.isEmpty
                              ? 'Henüz yazdırma kaydı bulunmuyor.'
                              : 'Filtre veya arama kriterine uyan kayıt yok.',
                        ),
                      )
                    : Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Expanded(
                            child: _buildHistoryTable(
                              context,
                              jobs: jobs,
                              baseById: baseById,
                              variantById: variantById,
                              selectedBase: selectedBase,
                              selectedJobId: selectedJob?.id,
                              isWide: isWide,
                            ),
                          ),
                          if (isWide && selectedJob != null) ...[
                            const VerticalDivider(width: 1),
                            SizedBox(
                              width: 360,
                              child: _PrintJobDetailPanel(
                                job: selectedJob,
                                base: baseById[selectedJob.baseTemplateId],
                                variant: selectedJob.variantId != null
                                    ? variantById[selectedJob.variantId!]
                                    : null,
                                isReprinting: _reprintingIds.contains(
                                  selectedJob.id,
                                ),
                                onClose: () =>
                                    setState(() => _selectedJobId = null),
                                onReprint: () => _handleReprintTap(
                                  selectedJob,
                                  resolveJobLabelTitle(
                                    selectedJob,
                                    baseById[selectedJob.baseTemplateId],
                                    selectedJob.variantId != null
                                        ? variantById[selectedJob.variantId!]
                                        : null,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildFilterBar(
    BuildContext context, {
    required List<BaseTemplate> baseTemplates,
    required String? activeBaseFilterId,
    required int totalCount,
  }) {
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
      child: Wrap(
        spacing: 10,
        runSpacing: 8,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          SizedBox(
            width: 300,
            child: TextField(
              controller: _searchCtrl,
              decoration: InputDecoration(
                hintText: 'Ara (Etiket, Lot No, Sayaç, Yazıcı...)',
                prefixIcon: const Icon(Icons.search, size: 19),
                suffixIcon: _searchCtrl.text.isEmpty
                    ? null
                    : IconButton(
                        tooltip: 'Temizle',
                        icon: const Icon(Icons.clear, size: 18),
                        onPressed: () => setState(() => _searchCtrl.clear()),
                      ),
                isDense: true,
                border: const OutlineInputBorder(),
              ),
              onChanged: (_) => setState(() {}),
            ),
          ),
          SizedBox(
            width: 240,
            child: DropdownButtonFormField<String?>(
              key: ValueKey('hist_base_$activeBaseFilterId'),
              initialValue: activeBaseFilterId,
              isExpanded: true,
              decoration: const InputDecoration(
                labelText: 'Base Şablon',
                isDense: true,
                border: OutlineInputBorder(),
              ),
              items: [
                const DropdownMenuItem(
                  value: null,
                  child: Text('Tüm Şablonlar', overflow: TextOverflow.ellipsis),
                ),
                for (final b in baseTemplates)
                  DropdownMenuItem(
                    value: b.id,
                    child: Text(
                      b.historyVisibleFields.isEmpty
                          ? b.name
                          : '${b.name} (${b.historyVisibleFields.length} alan)',
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
              ],
              onChanged: (v) => setState(() => _baseFilterId = v),
            ),
          ),
          SizedBox(
            width: 170,
            child: DropdownButtonFormField<PrintJobStatus?>(
              key: ValueKey('hist_status_$_statusFilter'),
              initialValue: _statusFilter,
              isExpanded: true,
              decoration: const InputDecoration(
                labelText: 'Durum',
                isDense: true,
                border: OutlineInputBorder(),
              ),
              items: const [
                DropdownMenuItem(value: null, child: Text('Tüm Durumlar')),
                DropdownMenuItem(
                  value: PrintJobStatus.completed,
                  child: Text('Tamamlandı'),
                ),
                DropdownMenuItem(
                  value: PrintJobStatus.failed,
                  child: Text('Hatalı'),
                ),
                DropdownMenuItem(
                  value: PrintJobStatus.printing,
                  child: Text('Yazdırılıyor'),
                ),
                DropdownMenuItem(
                  value: PrintJobStatus.queued,
                  child: Text('Sırada'),
                ),
              ],
              onChanged: (v) => setState(() => _statusFilter = v),
            ),
          ),
          Text(
            '$totalCount kayıt',
            style: Theme.of(
              context,
            ).textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant),
          ),
        ],
      ),
    );
  }

  Widget _buildNoPinnedFieldsBanner(
    BuildContext context,
    BaseTemplate selectedBase,
  ) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      color: cs.surfaceContainerHighest.withValues(alpha: 0.45),
      child: Row(
        children: [
          Icon(Icons.info_outline, size: 16, color: cs.primary),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              '"${selectedBase.name}" için geçmiş sütunu seçilmemiş. Base Şablon Ayarları veya Tasarımcı sağ panelindeki "Geçmiş Tablosu Alanları" bölümünden sütun ekleyebilirsiniz.',
              style: Theme.of(
                context,
              ).textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHistoryTable(
    BuildContext context, {
    required List<PrintJobRecord> jobs,
    required Map<String, BaseTemplate> baseById,
    required Map<String, ProductVariant> variantById,
    required BaseTemplate? selectedBase,
    required String? selectedJobId,
    required bool isWide,
  }) {
    final cs = Theme.of(context).colorScheme;
    final dynamicFields = selectedBase?.historyVisibleFields ?? const <String>[];

    final columns = <DataColumn>[
      const DataColumn(label: Text('Tarih / Saat')),
      DataColumn(
        label: Text(selectedBase == null ? 'Etiket / Şablon' : 'Etiket'),
      ),
      const DataColumn(label: Text('Yazıcı')),
      const DataColumn(label: Text('Adet'), numeric: true),
      const DataColumn(label: Text('Sayaç')),
      if (selectedBase != null)
        for (final key in dynamicFields)
          DataColumn(
            label: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (selectedBase.computedFields.containsKey(key)) ...[
                  Icon(Icons.functions, size: 14, color: cs.primary),
                  const SizedBox(width: 4),
                ],
                Text(key),
              ],
            ),
          )
      else
        const DataColumn(label: Text('Özet Alanlar')),
      const DataColumn(label: Text('Durum')),
      const DataColumn(label: Text('İşlem')),
    ];

    return Scrollbar(
      controller: _horizontalScrollCtrl,
      thumbVisibility: true,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(12),
        child: SingleChildScrollView(
          controller: _horizontalScrollCtrl,
          scrollDirection: Axis.horizontal,
          child: DataTable(
            showCheckboxColumn: false,
            headingRowHeight: 40,
            dataRowMinHeight: 50,
            dataRowMaxHeight: 64,
            horizontalMargin: 12,
            columnSpacing: 14,
            columns: columns,
            rows: [
              for (final job in jobs)
                _buildDataRow(
                  context,
                  job: job,
                  base: baseById[job.baseTemplateId],
                  variant: job.variantId != null
                      ? variantById[job.variantId!]
                      : null,
                  selectedBase: selectedBase,
                  dynamicFields: dynamicFields,
                  isSelected: job.id == selectedJobId,
                  isWide: isWide,
                ),
            ],
          ),
        ),
      ),
    );
  }

  DataRow _buildDataRow(
    BuildContext context, {
    required PrintJobRecord job,
    required BaseTemplate? base,
    required ProductVariant? variant,
    required BaseTemplate? selectedBase,
    required List<String> dynamicFields,
    required bool isSelected,
    required bool isWide,
  }) {
    final cs = Theme.of(context).colorScheme;
    final labelTitle = resolveJobLabelTitle(job, base, variant);
    final statusColor = _statusColor(job.status);
    final isBusy = _reprintingIds.contains(job.id);

    void onRowTap() {
      setState(() => _selectedJobId = job.id);
      if (!isWide) {
        _openDetailBottomSheet(job: job, base: base, variant: variant);
      }
    }

    return DataRow(
      selected: isSelected,
      onSelectChanged: (_) => onRowTap(),
      cells: [
        DataCell(
          Text(
            formatHistoryTimestamp(job.createdAt),
            style: const TextStyle(fontSize: 12),
          ),
        ),
        DataCell(
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 185),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  labelTitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (selectedBase == null && variant != null && base != null)
                  Text(
                    base.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 11, color: cs.onSurfaceVariant),
                  ),
              ],
            ),
          ),
        ),
        DataCell(
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 155),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  job.printerNameSnapshot,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 12),
                ),
                Text(
                  job.protocolUsed.toUpperCase(),
                  style: TextStyle(fontSize: 10.5, color: cs.onSurfaceVariant),
                ),
              ],
            ),
          ),
        ),
        DataCell(Text('${job.copies}', style: const TextStyle(fontSize: 12.5))),
        DataCell(
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 115),
            child: Text(
              job.counterRangeUsed ?? '—',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 12, fontFamily: 'monospace'),
            ),
          ),
        ),
        if (selectedBase != null)
          for (final key in dynamicFields)
            DataCell(
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 160),
                child: Text(
                  (job.resolvedDataSnapshot[key] ?? '').isEmpty
                      ? '—'
                      : job.resolvedDataSnapshot[key]!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 12.5),
                ),
              ),
            )
        else
          DataCell(_buildPinnedSummaryCell(context, job, base)),
        DataCell(
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: statusColor.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: statusColor.withValues(alpha: 0.45)),
            ),
            child: Text(
              statusLabelTr(job.status),
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: statusColor,
              ),
            ),
          ),
        ),
        DataCell(
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                tooltip: 'Detayları Gör',
                visualDensity: VisualDensity.compact,
                icon: const Icon(Icons.visibility_outlined, size: 18),
                onPressed: onRowTap,
              ),
              isBusy
                  ? const SizedBox(
                      width: 32,
                      height: 32,
                      child: Center(
                        child: SizedBox(
                          width: 15,
                          height: 15,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                      ),
                    )
                  : IconButton(
                      tooltip: 'Tekrar Yazdır',
                      visualDensity: VisualDensity.compact,
                      icon: const Icon(Icons.replay, size: 18),
                      onPressed: () => _handleReprintTap(job, labelTitle),
                    ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildPinnedSummaryCell(
    BuildContext context,
    PrintJobRecord job,
    BaseTemplate? base,
  ) {
    final cs = Theme.of(context).colorScheme;
    final pinned = base?.historyVisibleFields ?? const <String>[];
    final items = <MapEntry<String, String>>[
      for (final key in pinned)
        if ((job.resolvedDataSnapshot[key] ?? '').isNotEmpty)
          MapEntry(key, job.resolvedDataSnapshot[key]!),
    ];

    if (items.isEmpty) {
      final count = job.resolvedDataSnapshot.length;
      if (count == 0) {
        return Text('—', style: TextStyle(color: cs.onSurfaceVariant));
      }
      return Text(
        '$count alan (detay için tıkla)',
        style: TextStyle(fontSize: 11.5, color: cs.onSurfaceVariant),
      );
    }

    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 240),
      child: Wrap(
        spacing: 5,
        runSpacing: 4,
        children: [
          for (final item in items.take(4))
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
              decoration: BoxDecoration(
                color: cs.surfaceContainerHighest.withValues(alpha: 0.65),
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: cs.outlineVariant),
              ),
              child: Text(
                '${item.key}: ${item.value}',
                style: const TextStyle(fontSize: 11.5),
              ),
            ),
          if (items.length > 4)
            Text(
              '+${items.length - 4}',
              style: TextStyle(fontSize: 11, color: cs.onSurfaceVariant),
            ),
        ],
      ),
    );
  }

  void _openDetailBottomSheet({
    required PrintJobRecord job,
    required BaseTemplate? base,
    required ProductVariant? variant,
  }) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => SizedBox(
        height: MediaQuery.of(ctx).size.height * 0.72,
        child: _PrintJobDetailPanel(
          job: job,
          base: base,
          variant: variant,
          isReprinting: _reprintingIds.contains(job.id),
          onClose: () => Navigator.of(ctx).pop(),
          onReprint: () {
            Navigator.of(ctx).pop();
            _handleReprintTap(job, resolveJobLabelTitle(job, base, variant));
          },
        ),
      ),
    );
  }

  Future<void> _exportCsv({
    required List<PrintJobRecord> jobs,
    required Map<String, BaseTemplate> baseById,
    required Map<String, ProductVariant> variantById,
    required BaseTemplate? selectedBase,
  }) async {
    final bytes = buildPrintHistoryCsvBytes(
      jobs: jobs,
      baseById: baseById,
      variantById: variantById,
      selectedBase: selectedBase,
    );
    final slug = selectedBase == null
        ? 'tum_sablonlar'
        : selectedBase.name
              .toLowerCase()
              .replaceAll(RegExp(r'[^a-z0-9]+'), '_')
              .replaceAll(RegExp(r'^_+|_+$'), '');
    final now = DateTime.now();
    String p2(int n) => n.toString().padLeft(2, '0');
    final stamp =
        '${now.year}${p2(now.month)}${p2(now.day)}_${p2(now.hour)}${p2(now.minute)}';
    final filename =
        'yazdirma_gecmisi_${slug.isEmpty ? "sablon" : slug}_$stamp.csv';
    final saved = await exportCompiledFile(
      bytes: bytes,
      filename: filename,
      mimeType: 'text/csv;charset=utf-8',
    );
    if (mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('CSV dışa aktarıldı: $saved')));
    }
  }

  Future<void> _handleReprintTap(PrintJobRecord job, String labelTitle) async {
    final hasCounter =
        job.counterRangeUsed != null && job.counterRangeUsed!.trim().isNotEmpty;
    final mode = await _showReprintDialog(
      job: job,
      labelTitle: labelTitle,
      hasCounter: hasCounter,
    );
    if (mode == null || !mounted) return;

    setState(() => _reprintingIds.add(job.id));
    try {
      final msg = await ref
          .read(workspaceProvider.notifier)
          .reprintHistoryJob(job, counterMode: mode);
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(msg)));
      }
    } finally {
      if (mounted) {
        setState(() => _reprintingIds.remove(job.id));
      }
    }
  }

  Future<ReprintCounterMode?> _showReprintDialog({
    required PrintJobRecord job,
    required String labelTitle,
    required bool hasCounter,
  }) {
    final cs = Theme.of(context).colorScheme;
    if (!hasCounter) {
      return showDialog<ReprintCounterMode>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Tekrar Yazdır'),
          content: Text(
            '$labelTitle (${job.copies} adet)\n'
            'Yazıcı: ${job.printerNameSnapshot}\n\n'
            'Bu yazdırma işlemi tekrar gönderilsin mi?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Vazgeç'),
            ),
            FilledButton.icon(
              onPressed: () =>
                  Navigator.of(ctx).pop(ReprintCounterMode.sameNumber),
              icon: const Icon(Icons.print),
              label: const Text('Tekrar Yazdır'),
            ),
          ],
        ),
      );
    }

    return showDialog<ReprintCounterMode>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Tekrar Yazdır'),
        content: SizedBox(
          width: 440,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                '$labelTitle  •  ${job.copies} adet',
                style: Theme.of(ctx).textTheme.titleSmall,
              ),
              const SizedBox(height: 2),
              Text(
                '${job.printerNameSnapshot}  •  Orijinal Sayaç: ${job.counterRangeUsed}',
                style: Theme.of(ctx).textTheme.bodySmall?.copyWith(
                  color: cs.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 16),
              _ReprintModeOptionCard(
                icon: Icons.replay,
                accentColor: cs.primary,
                title: 'Aynı Numarayı Tekrar Bas',
                subtitle:
                    'Orijinal numarayı (${job.counterRangeUsed}) tekrar basar. Aktif sayaç ilerlemez.',
                onTap: () =>
                    Navigator.of(ctx).pop(ReprintCounterMode.sameNumber),
              ),
              const SizedBox(height: 10),
              _ReprintModeOptionCard(
                icon: Icons.skip_next,
                accentColor: cs.secondary,
                title: 'Sıradaki Numarayla Bas',
                subtitle:
                    'Aktif sayacın kaldığı yerden yeni numara verir ve sayacı ilerletir.',
                onTap: () =>
                    Navigator.of(ctx).pop(ReprintCounterMode.nextNumber),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Vazgeç'),
          ),
        ],
      ),
    );
  }

  static Color _statusColor(PrintJobStatus status) {
    return switch (status) {
      PrintJobStatus.completed => Colors.green,
      PrintJobStatus.failed => Colors.red,
      PrintJobStatus.printing => Colors.blue,
      PrintJobStatus.queued => Colors.orange,
      PrintJobStatus.cancelled => Colors.grey,
    };
  }
}

class _PrintJobDetailPanel extends StatelessWidget {
  const _PrintJobDetailPanel({
    required this.job,
    required this.base,
    required this.variant,
    required this.isReprinting,
    required this.onClose,
    required this.onReprint,
  });

  final PrintJobRecord job;
  final BaseTemplate? base;
  final ProductVariant? variant;
  final bool isReprinting;
  final VoidCallback onClose;
  final VoidCallback onReprint;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final title = resolveJobLabelTitle(job, base, variant);
    final pinned = base?.historyVisibleFields ?? const <String>[];
    final pinnedSet = pinned.toSet();
    final snapshot = job.resolvedDataSnapshot;

    final orderedKeys = <String>[
      for (final k in pinned)
        if (snapshot.containsKey(k)) k,
      ...snapshot.keys.where((k) => !pinnedSet.contains(k)).toList()..sort(),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 8, 8),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (base != null)
                      Text(
                        'Şablon: ${base!.name}',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: cs.onSurfaceVariant,
                        ),
                      ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Kapat',
                icon: const Icon(Icons.close),
                onPressed: onClose,
              ),
            ],
          ),
        ),
        const Divider(height: 1),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _metaRow(context, 'Durum', statusLabelTr(job.status)),
              _metaRow(
                context,
                'Tarih / Saat',
                formatHistoryTimestamp(job.createdAt),
              ),
              _metaRow(
                context,
                'Yazıcı',
                '${job.printerNameSnapshot} (${job.protocolUsed.toUpperCase()})',
              ),
              _metaRow(context, 'Adet', '${job.copies}'),
              if (job.counterRangeUsed != null &&
                  job.counterRangeUsed!.isNotEmpty)
                _metaRow(context, 'Sayaç', job.counterRangeUsed!),
              _metaRow(context, 'İş Kodu', job.id),
              if (job.errorMessage != null &&
                  job.errorMessage!.trim().isNotEmpty) ...[
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: cs.errorContainer.withValues(alpha: 0.45),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: cs.error.withValues(alpha: 0.5)),
                  ),
                  child: Text(
                    'Hata: ${job.errorMessage}',
                    style: TextStyle(fontSize: 12, color: cs.onErrorContainer),
                  ),
                ),
              ],
              const Divider(height: 24),
              Row(
                children: [
                  Icon(Icons.fact_check_outlined, size: 16, color: cs.primary),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      'Baskı Anı Verileri (${orderedKeys.length})',
                      style: theme.textTheme.titleSmall,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              if (orderedKeys.isEmpty)
                Text(
                  'Bu baskı için kayıtlı değişken verisi bulunmuyor.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: cs.onSurfaceVariant,
                    fontStyle: FontStyle.italic,
                  ),
                )
              else
                Container(
                  decoration: BoxDecoration(
                    border: Border.all(color: cs.outlineVariant),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Column(
                    children: [
                      for (var i = 0; i < orderedKeys.length; i++) ...[
                        if (i > 0) const Divider(height: 1),
                        _snapshotFieldRow(
                          context,
                          keyName: orderedKeys[i],
                          value: snapshot[orderedKeys[i]] ?? '',
                          isPinned: pinnedSet.contains(orderedKeys[i]),
                          isComputed:
                              base?.computedFields.containsKey(
                                orderedKeys[i],
                              ) ??
                              false,
                        ),
                      ],
                    ],
                  ),
                ),
            ],
          ),
        ),
        const Divider(height: 1),
        Padding(
          padding: const EdgeInsets.all(12),
          child: FilledButton.icon(
            onPressed: isReprinting ? null : onReprint,
            icon: isReprinting
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.replay),
            label: const Text('Tekrar Yazdır'),
          ),
        ),
      ],
    );
  }

  Widget _metaRow(BuildContext context, String label, String value) {
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 96,
            child: Text(
              label,
              style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant),
            ),
          ),
          Expanded(
            child: SelectableText(
              value,
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _snapshotFieldRow(
    BuildContext context, {
    required String keyName,
    required String value,
    required bool isPinned,
    required bool isComputed,
  }) {
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 4,
            child: Row(
              children: [
                if (isPinned)
                  Padding(
                    padding: const EdgeInsets.only(right: 4),
                    child: Icon(Icons.push_pin, size: 13, color: cs.primary),
                  ),
                if (isComputed)
                  Padding(
                    padding: const EdgeInsets.only(right: 4),
                    child: Icon(Icons.functions, size: 14, color: cs.secondary),
                  ),
                Expanded(
                  child: Text(
                    keyName,
                    style: TextStyle(
                      fontSize: 12,
                      color: cs.onSurfaceVariant,
                      fontWeight: isPinned ? FontWeight.w600 : FontWeight.w400,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            flex: 5,
            child: SelectableText(
              value,
              textAlign: TextAlign.right,
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ReprintModeOptionCard extends StatelessWidget {
  const _ReprintModeOptionCard({
    required this.icon,
    required this.accentColor,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final Color accentColor;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Material(
      color: cs.surfaceContainerHighest.withValues(alpha: 0.45),
      borderRadius: BorderRadius.circular(12),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            border: Border.all(color: cs.outlineVariant),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: [
              CircleAvatar(
                radius: 20,
                backgroundColor: accentColor.withValues(alpha: 0.16),
                child: Icon(icon, color: accentColor),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: cs.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right, color: cs.onSurfaceVariant),
            ],
          ),
        ),
      ),
    );
  }
}
