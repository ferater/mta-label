import 'dart:convert';

import 'package:excel_plus/excel_plus.dart';
import 'package:mta_data_sources/mta_data_sources.dart';
import 'package:test/test.dart';

void main() {
  test('CsvDataSourceAdapter parses semicolon-delimited Turkish UTF-8 CSV with BOM', () async {
    const adapter = CsvDataSourceAdapter();
    const csv = '\uFEFFsku;product_name;gtin\r\nURN-1;Çiğ Köfte 500g;08690000000012\r\nURN-2;Şekerpare;08690000000029\r\n';
    final parsed = await adapter.parseBytes(utf8.encode(csv));

    expect(parsed.columns.map((c) => c.name), equals(['sku', 'product_name', 'gtin']));
    expect(parsed.rows.length, equals(2));
    expect(parsed.rows.first['product_name'], equals('Çiğ Köfte 500g'));
  });

  test('JsonDataSourceAdapter parses object arrays', () async {
    const adapter = JsonDataSourceAdapter();
    final jsonBytes = utf8.encode('[{"sku":"A1","name":"Ürün A"},{"sku":"A2","name":"Ürün B"}]');
    final parsed = await adapter.parseBytes(jsonBytes);

    expect(parsed.rows.length, equals(2));
    expect(parsed.rows[1]['name'], equals('Ürün B'));
  });

  test('ExcelDataSourceAdapter parses .xlsx workbooks', () async {
    final excel = Excel.createExcel();
    final sheet = excel[excel.getDefaultSheet()!];
    sheet.appendRow([TextCellValue('sku'), TextCellValue('urun')]);
    sheet.appendRow([TextCellValue('K-10'), TextCellValue('Baklava 1kg')]);
    final bytes = excel.save()!;

    const adapter = ExcelDataSourceAdapter();
    final parsed = await adapter.parseBytes(bytes);

    expect(parsed.columns.map((c) => c.name), equals(['sku', 'urun']));
    expect(parsed.rows.length, equals(1));
    expect(parsed.rows.first['urun'], equals('Baklava 1kg'));
  });
}
