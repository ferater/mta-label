/// Pure filtering, formatting, and UTF-8 BOM CSV export helpers for Print History.
library;

import 'dart:convert';
import 'dart:typed_data';

import 'package:mta_label_domain/mta_label_domain.dart';

String resolveJobLabelTitle(
  PrintJobRecord job,
  BaseTemplate? base,
  ProductVariant? variant,
) {
  if (variant != null) return variant.name;
  if (base != null) return base.name;
  return job.variantId ?? job.baseTemplateId;
}

String formatHistoryTimestamp(DateTime utc) {
  final local = utc.toLocal();
  String p2(int n) => n.toString().padLeft(2, '0');
  return '${p2(local.day)}.${p2(local.month)}.${local.year} '
      '${p2(local.hour)}:${p2(local.minute)}:${p2(local.second)}';
}

String statusLabelTr(PrintJobStatus status) {
  return switch (status) {
    PrintJobStatus.completed => 'Tamamlandı',
    PrintJobStatus.failed => 'Hatalı',
    PrintJobStatus.printing => 'Yazdırılıyor',
    PrintJobStatus.queued => 'Sırada',
    PrintJobStatus.cancelled => 'İptal Edildi',
  };
}

/// Filters print history records by optional Base template, job status, and
/// case-insensitive free-text query matching label/template names, printer,
/// counter range, and all snapshotted runtime/computed field values.
List<PrintJobRecord> filterPrintJobs({
  required List<PrintJobRecord> jobs,
  required Map<String, BaseTemplate> baseById,
  required Map<String, ProductVariant> variantById,
  String? baseTemplateIdFilter,
  PrintJobStatus? statusFilter,
  String searchQuery = '',
}) {
  final q = searchQuery.trim().toLowerCase();
  return jobs
      .where((job) {
        if (baseTemplateIdFilter != null &&
            job.baseTemplateId != baseTemplateIdFilter) {
          return false;
        }
        if (statusFilter != null && job.status != statusFilter) {
          return false;
        }
        if (q.isEmpty) return true;

        final base = baseById[job.baseTemplateId];
        final variant = job.variantId != null
            ? variantById[job.variantId!]
            : null;
        if (resolveJobLabelTitle(job, base, variant).toLowerCase().contains(q)) {
          return true;
        }
        if ((base?.name.toLowerCase().contains(q) ?? false) ||
            (variant?.sku.toLowerCase().contains(q) ?? false) ||
            job.printerNameSnapshot.toLowerCase().contains(q) ||
            job.protocolUsed.toLowerCase().contains(q) ||
            statusLabelTr(job.status).toLowerCase().contains(q) ||
            (job.counterRangeUsed?.toLowerCase().contains(q) ?? false) ||
            (job.errorMessage?.toLowerCase().contains(q) ?? false)) {
          return true;
        }
        for (final entry in job.resolvedDataSnapshot.entries) {
          if (entry.key.toLowerCase().contains(q) ||
              entry.value.toLowerCase().contains(q)) {
            return true;
          }
        }
        return false;
      })
      .toList(growable: false);
}

/// Builds a UTF-8 BOM encoded RFC 4180 CSV export of [jobs].
///
/// When [selectedBase] is non-null, emits one dynamic column per key in
/// `selectedBase.historyVisibleFields`. Otherwise emits a compact
/// `Özet Alanlar` column summarizing each job's Base-pinned fields.
Uint8List buildPrintHistoryCsvBytes({
  required List<PrintJobRecord> jobs,
  required Map<String, BaseTemplate> baseById,
  required Map<String, ProductVariant> variantById,
  BaseTemplate? selectedBase,
}) {
  final dynamicFields = selectedBase?.historyVisibleFields ?? const <String>[];
  final headers = <String>[
    'Tarih / Saat',
    'Etiket',
    'Şablon',
    'Yazıcı',
    'Protokol',
    'Adet',
    'Sayaç',
    if (selectedBase != null)
      ...dynamicFields
    else
      'Özet Alanlar',
    'Durum',
    'Hata',
  ];

  final lines = <String>[_csvRow(headers)];
  for (final job in jobs) {
    final base = baseById[job.baseTemplateId];
    final variant = job.variantId != null ? variantById[job.variantId!] : null;
    final labelTitle = resolveJobLabelTitle(job, base, variant);
    final baseName = base?.name ?? job.baseTemplateId;

    final row = <String>[
      formatHistoryTimestamp(job.createdAt),
      labelTitle,
      baseName,
      job.printerNameSnapshot,
      job.protocolUsed.toUpperCase(),
      job.copies.toString(),
      job.counterRangeUsed ?? '',
      if (selectedBase != null)
        for (final key in dynamicFields) job.resolvedDataSnapshot[key] ?? ''
      else
        _buildPinnedSummaryText(job, base),
      statusLabelTr(job.status),
      job.errorMessage ?? '',
    ];
    lines.add(_csvRow(row));
  }

  final csvText = lines.join('\r\n');
  final utf8Bytes = utf8.encode(csvText);
  // Prepend UTF-8 BOM (EF BB BF) so Excel on Windows renders Turkish chars cleanly.
  final out = Uint8List(3 + utf8Bytes.length)
    ..[0] = 0xEF
    ..[1] = 0xBB
    ..[2] = 0xBF
    ..setRange(3, 3 + utf8Bytes.length, utf8Bytes);
  return out;
}

String _buildPinnedSummaryText(PrintJobRecord job, BaseTemplate? base) {
  final pinned = base?.historyVisibleFields ?? const <String>[];
  final parts = <String>[];
  for (final key in pinned) {
    final v = job.resolvedDataSnapshot[key];
    if (v != null && v.isNotEmpty) {
      parts.add('$key=$v');
    }
  }
  return parts.join(' | ');
}

String _csvRow(List<String> cells) => cells.map(_escapeCsvCell).join(',');

String _escapeCsvCell(String value) {
  final needsQuotes =
      value.contains(',') ||
      value.contains('"') ||
      value.contains('\n') ||
      value.contains('\r');
  if (!needsQuotes) return value;
  return '"${value.replaceAll('"', '""')}"';
}
