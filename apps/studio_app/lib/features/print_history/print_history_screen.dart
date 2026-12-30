/// Print History & Audit Log screen with filtering and counter-aware reprint.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mta_api_contracts/mta_api_contracts.dart';
import 'package:mta_label_domain/mta_label_domain.dart';

import '../../app/providers.dart';

class PrintHistoryScreen extends ConsumerStatefulWidget {
  const PrintHistoryScreen({super.key});

  @override
  ConsumerState<PrintHistoryScreen> createState() => _PrintHistoryScreenState();
}

class _PrintHistoryScreenState extends ConsumerState<PrintHistoryScreen> {
  PrintJobStatus? _statusFilter;
  final Set<String> _reprintingIds = <String>{};

  @override
  Widget build(BuildContext context) {
    final ws = ref.watch(workspaceProvider);
    final baseById = {for (final b in ws.baseTemplates) b.id: b};
    final variantById = {for (final v in ws.variants) v.id: v};
    final jobs = ws.printJobs
        .where((j) => _statusFilter == null || j.status == _statusFilter)
        .toList(growable: false);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Yazdırma Geçmişi'),
        actions: [
          DropdownButton<PrintJobStatus?>(
            value: _statusFilter,
            underline: const SizedBox.shrink(),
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
          IconButton(
            tooltip: 'Yenile',
            onPressed: () => ref.read(workspaceProvider.notifier).refreshAll(),
            icon: const Icon(Icons.refresh),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: jobs.isEmpty
          ? const Center(child: Text('Henüz yazdırma kaydı bulunmuyor.'))
          : ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: jobs.length,
              separatorBuilder: (_, _) => const SizedBox(height: 8),
              itemBuilder: (ctx, i) {
                final job = jobs[i];
                final base = baseById[job.baseTemplateId];
                final variant = job.variantId != null
                    ? variantById[job.variantId!]
                    : null;
                final labelTitle = _resolveJobTitle(job, base, variant);
                final color = _statusColor(job.status);
                final isBusy = _reprintingIds.contains(job.id);

                return Card(
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: color.withValues(alpha: 0.16),
                      child: Icon(Icons.receipt_long, color: color),
                    ),
                    title: Text(
                      '$labelTitle  •  ${job.copies} adet',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    subtitle: Text(
                      _buildSubtitle(job, base: base, variant: variant),
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Chip(
                          label: Text(_statusLabel(job.status)),
                          side: BorderSide(color: color.withValues(alpha: 0.45)),
                        ),
                        const SizedBox(width: 6),
                        isBusy
                            ? const SizedBox(
                                width: 40,
                                height: 40,
                                child: Center(
                                  child: SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  ),
                                ),
                              )
                            : IconButton(
                                tooltip: 'Tekrar Yazdır',
                                icon: const Icon(Icons.replay),
                                onPressed: () =>
                                    _handleReprintTap(job, labelTitle),
                              ),
                      ],
                    ),
                  ),
                );
              },
            ),
    );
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

  static String _resolveJobTitle(
    PrintJobRecord job,
    BaseTemplate? base,
    ProductVariant? variant,
  ) {
    if (variant != null) {
      return variant.name;
    }
    if (base != null) {
      return base.name;
    }
    return job.variantId ?? job.baseTemplateId;
  }

  static String _buildSubtitle(
    PrintJobRecord job, {
    required BaseTemplate? base,
    required ProductVariant? variant,
  }) {
    final parts = <String>[
      '${job.printerNameSnapshot} (${job.protocolUsed.toUpperCase()})',
      if (variant != null && base != null) 'Şablon: ${base.name}',
      _formatTimestamp(job.createdAt),
      if (job.counterRangeUsed != null &&
          job.counterRangeUsed!.trim().isNotEmpty)
        'Sayaç: ${job.counterRangeUsed}',
    ];
    final line1 = parts.join('  •  ');
    if (job.errorMessage != null && job.errorMessage!.trim().isNotEmpty) {
      return '$line1\nHata: ${job.errorMessage}';
    }
    return line1;
  }

  static String _formatTimestamp(DateTime utc) {
    final local = utc.toLocal();
    String p2(int n) => n.toString().padLeft(2, '0');
    return '${p2(local.day)}.${p2(local.month)}.${local.year} '
        '${p2(local.hour)}:${p2(local.minute)}:${p2(local.second)}';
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

  static String _statusLabel(PrintJobStatus status) {
    return switch (status) {
      PrintJobStatus.completed => 'Tamamlandı',
      PrintJobStatus.failed => 'Hatalı',
      PrintJobStatus.printing => 'Yazdırılıyor',
      PrintJobStatus.queued => 'Sırada',
      PrintJobStatus.cancelled => 'İptal Edildi',
    };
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
