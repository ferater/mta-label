/// Print History & Audit Log screen with filtering and 1-click reprint.
library;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mta_label_domain/mta_label_domain.dart';

import '../../app/providers.dart';

class PrintHistoryScreen extends ConsumerStatefulWidget {
  const PrintHistoryScreen({super.key});

  @override
  ConsumerState<PrintHistoryScreen> createState() => _PrintHistoryScreenState();
}

class _PrintHistoryScreenState extends ConsumerState<PrintHistoryScreen> {
  PrintJobStatus? _statusFilter;

  @override
  Widget build(BuildContext context) {
    final ws = ref.watch(workspaceProvider);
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
          ? const Center(
              child: Text('Henüz yazdırma kaydı bulunmuyor.'),
            )
          : ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: jobs.length,
              separatorBuilder: (_, _) => const SizedBox(height: 8),
              itemBuilder: (ctx, i) {
                final job = jobs[i];
                final color = switch (job.status) {
                  PrintJobStatus.completed => Colors.green,
                  PrintJobStatus.failed => Colors.red,
                  PrintJobStatus.printing => Colors.blue,
                  _ => Colors.orange,
                };
                return Card(
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: color.withValues(alpha: 0.16),
                      child: Icon(Icons.receipt_long, color: color),
                    ),
                    title: Text(
                      '${job.printerNameSnapshot}  •  ${job.copies} adet  •  ${job.protocolUsed.toUpperCase()}',
                    ),
                    subtitle: Text(
                      'Şablon: ${job.baseTemplateId}'
                      '${job.variantId != null ? " / ${job.variantId}" : ""}'
                      '${job.counterRangeUsed != null ? "  •  Sayaç: ${job.counterRangeUsed}" : ""}'
                      '${job.errorMessage != null ? "\nHata: ${job.errorMessage}" : ""}',
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Chip(label: Text(job.status.name)),
                        const SizedBox(width: 6),
                        IconButton(
                          tooltip: 'Tekrar Yazdır',
                          icon: const Icon(Icons.replay),
                          onPressed: () async {
                            final msg = await ref
                                .read(workspaceProvider.notifier)
                                .reprintHistoryJob(job);
                            if (context.mounted) {
                              ScaffoldMessenger.of(
                                context,
                              ).showSnackBar(SnackBar(content: Text(msg)));
                            }
                          },
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
    );
  }
}
