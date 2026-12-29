/// Modular data source adapter port for CSV, Excel, JSON, and future DBs.
library;

/// Column metadata discovered from an external data source.
class FieldSchema {
  const FieldSchema({
    required this.name,
    this.sampleValue = '',
  });

  final String name;
  final String sampleValue;

  Map<String, Object?> toJson() => {
    'name': name,
    'sampleValue': sampleValue,
  };
}

/// Result of parsing a data source preview or stream.
class ParsedDataSet {
  const ParsedDataSet({
    required this.columns,
    required this.rows,
  });

  final List<FieldSchema> columns;
  final List<Map<String, String>> rows;
}

/// Pluggable adapter interface for tabular label data sources.
abstract interface class DataSourceAdapter {
  String get sourceType;

  /// Parses raw file bytes (or UTF-8 text bytes) into schema + row maps.
  Future<ParsedDataSet> parseBytes(
    List<int> bytes, {
    String? sheetName,
    int? maxRows,
  });
}
