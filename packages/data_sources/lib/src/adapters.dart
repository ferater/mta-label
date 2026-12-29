/// CSV, Excel (`.xlsx`), and JSON implementations of [DataSourceAdapter].
library;

import 'dart:convert';

import 'package:csv/csv.dart';
import 'package:excel_plus/excel_plus.dart';
import 'package:mta_core_contracts/mta_core_contracts.dart';

/// Parses UTF-8 CSV files (handling UTF-8 BOM and `,` or `;` delimiters).
class CsvDataSourceAdapter implements DataSourceAdapter {
  const CsvDataSourceAdapter();

  @override
  String get sourceType => 'csv';

  @override
  Future<ParsedDataSet> parseBytes(
    List<int> bytes, {
    String? sheetName,
    int? maxRows,
  }) async {
    var content = utf8.decode(bytes, allowMalformed: true);
    if (content.startsWith('\uFEFF')) {
      content = content.substring(1);
    }
    if (content.trim().isEmpty) {
      return const ParsedDataSet(columns: [], rows: []);
    }

    final firstLine = content.split(RegExp(r'\r?\n')).first;
    final delimiter =
        ';'.allMatches(firstLine).length > ','.allMatches(firstLine).length
        ? ';'
        : ',';

    final rawRows = CsvToListConverter(
      fieldDelimiter: delimiter,
      eol: content.contains('\r\n') ? '\r\n' : '\n',
      shouldParseNumbers: false,
    ).convert(content);

    if (rawRows.isEmpty) {
      return const ParsedDataSet(columns: [], rows: []);
    }

    final headers = rawRows.first
        .map((cell) => cell.toString().trim())
        .toList(growable: false);
    final rows = <Map<String, String>>[];
    final limit = maxRows != null ? maxRows + 1 : rawRows.length;

    for (var i = 1; i < rawRows.length && i < limit; i++) {
      final rawRow = rawRows[i];
      if (rawRow.every((c) => c.toString().trim().isEmpty)) continue;
      final rowMap = <String, String>{};
      for (var c = 0; c < headers.length; c++) {
        if (headers[c].isEmpty) continue;
        rowMap[headers[c]] = c < rawRow.length ? rawRow[c].toString().trim() : '';
      }
      rows.add(Map<String, String>.unmodifiable(rowMap));
    }

    final columns = [
      for (final h in headers)
        if (h.isNotEmpty)
          FieldSchema(
            name: h,
            sampleValue: rows.isNotEmpty ? (rows.first[h] ?? '') : '',
          ),
    ];

    return ParsedDataSet(
      columns: List<FieldSchema>.unmodifiable(columns),
      rows: List<Map<String, String>>.unmodifiable(rows),
    );
  }
}

/// Parses `.xlsx` spreadsheets using streaming-capable `excel_plus` (MIT).
class ExcelDataSourceAdapter implements DataSourceAdapter {
  const ExcelDataSourceAdapter();

  @override
  String get sourceType => 'xlsx';

  @override
  Future<ParsedDataSet> parseBytes(
    List<int> bytes, {
    String? sheetName,
    int? maxRows,
  }) async {
    final excel = Excel.decodeBytes(bytes);
    if (excel.tables.isEmpty) {
      return const ParsedDataSet(columns: [], rows: []);
    }
    final selectedName = (sheetName != null && excel.tables.containsKey(sheetName))
        ? sheetName
        : excel.tables.keys.first;
    final sheet = excel.tables[selectedName];
    if (sheet == null || sheet.rows.isEmpty) {
      return const ParsedDataSet(columns: [], rows: []);
    }

    final headers = sheet.rows.first
        .map((cell) => (cell?.value?.toString() ?? '').trim())
        .toList(growable: false);
    final rows = <Map<String, String>>[];
    final limit = maxRows != null ? maxRows + 1 : sheet.rows.length;

    for (var i = 1; i < sheet.rows.length && i < limit; i++) {
      final rawRow = sheet.rows[i];
      final rowMap = <String, String>{};
      var hasValue = false;
      for (var c = 0; c < headers.length; c++) {
        if (headers[c].isEmpty) continue;
        final val = c < rawRow.length
            ? (rawRow[c]?.value?.toString() ?? '').trim()
            : '';
        if (val.isNotEmpty) hasValue = true;
        rowMap[headers[c]] = val;
      }
      if (hasValue) rows.add(Map<String, String>.unmodifiable(rowMap));
    }

    final columns = [
      for (final h in headers)
        if (h.isNotEmpty)
          FieldSchema(
            name: h,
            sampleValue: rows.isNotEmpty ? (rows.first[h] ?? '') : '',
          ),
    ];

    return ParsedDataSet(
      columns: List<FieldSchema>.unmodifiable(columns),
      rows: List<Map<String, String>>.unmodifiable(rows),
    );
  }
}

/// Parses a JSON array of objects (`[{"sku": "...", "name": "..."}]`).
class JsonDataSourceAdapter implements DataSourceAdapter {
  const JsonDataSourceAdapter();

  @override
  String get sourceType => 'json';

  @override
  Future<ParsedDataSet> parseBytes(
    List<int> bytes, {
    String? sheetName,
    int? maxRows,
  }) async {
    final decoded = jsonDecode(utf8.decode(bytes));
    if (decoded is! List) {
      throw const FormatException('JSON data source must be a JSON array');
    }
    final columnNames = <String>{};
    final rows = <Map<String, String>>[];
    final limit = maxRows ?? decoded.length;

    for (var i = 0; i < decoded.length && i < limit; i++) {
      final item = decoded[i];
      if (item is! Map) continue;
      final row = <String, String>{};
      for (final entry in item.entries) {
        final key = entry.key.toString();
        columnNames.add(key);
        row[key] = entry.value?.toString() ?? '';
      }
      rows.add(Map<String, String>.unmodifiable(row));
    }

    final columns = [
      for (final name in columnNames)
        FieldSchema(
          name: name,
          sampleValue: rows.isNotEmpty ? (rows.first[name] ?? '') : '',
        ),
    ];

    return ParsedDataSet(
      columns: List<FieldSchema>.unmodifiable(columns),
      rows: List<Map<String, String>>.unmodifiable(rows),
    );
  }
}
