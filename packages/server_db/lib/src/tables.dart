/// Modular Drift table definitions portable across SQLite WAL and PostgreSQL.
library;

import 'package:drift/drift.dart';

class PrintersTable extends Table {
  @override
  String get tableName => 'printers';

  TextColumn get id => text()();
  TextColumn get name => text()();
  TextColumn get model => text().withDefault(const Constant(''))();
  TextColumn get protocolId => text()();
  TextColumn get transportType => text().withDefault(const Constant('tcp9100'))();
  TextColumn get host => text().withDefault(const Constant(''))();
  IntColumn get port => integer().withDefault(const Constant(9100))();
  IntColumn get dpi => integer().withDefault(const Constant(203))();
  IntColumn get maxWidthUm => integer().withDefault(const Constant(104000))();
  TextColumn get textRenderMode =>
      text().withDefault(const Constant('smartHybrid'))();
  TextColumn get residentUnicodeFontName => text().nullable()();
  BoolColumn get isActive => boolean().withDefault(const Constant(true))();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

class BaseTemplatesTable extends Table {
  @override
  String get tableName => 'base_templates';

  TextColumn get id => text()();
  TextColumn get name => text()();
  TextColumn get description => text().withDefault(const Constant(''))();
  TextColumn get defaultPrinterId =>
      text().nullable().references(PrintersTable, #id, onDelete: KeyAction.setNull)();
  TextColumn get mediaSpecJson => text()();
  TextColumn get elementsJson => text()();
  TextColumn get elementOrderJson => text()();
  TextColumn get defaultFieldValuesJson =>
      text().withDefault(const Constant('{}'))();
  TextColumn get counterDefaultsJson =>
      text().withDefault(const Constant('{}'))();
  TextColumn get computedFieldsJson =>
      text().withDefault(const Constant('{}'))();
  TextColumn get historyVisibleFieldsJson =>
      text().withDefault(const Constant('[]'))();
  IntColumn get version => integer().withDefault(const Constant(1))();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

class ProductVariantsTable extends Table {
  @override
  String get tableName => 'product_variants';

  TextColumn get id => text()();
  TextColumn get baseTemplateId => text().references(
    BaseTemplatesTable,
    #id,
    onDelete: KeyAction.cascade,
  )();
  TextColumn get sku => text()();
  TextColumn get name => text()();
  TextColumn get defaultPrinterIdOverride =>
      text().nullable().references(PrintersTable, #id, onDelete: KeyAction.setNull)();
  TextColumn get fieldValuesJson => text().withDefault(const Constant('{}'))();
  TextColumn get overridesJson => text().withDefault(const Constant('{}'))();
  TextColumn get hiddenElementIdsJson =>
      text().withDefault(const Constant('[]'))();
  TextColumn get addedElementsJson => text().withDefault(const Constant('{}'))();
  TextColumn get elementOrderOverrideJson => text().nullable()();
  IntColumn get version => integer().withDefault(const Constant(1))();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

class PrintJobsTable extends Table {
  @override
  String get tableName => 'print_jobs';

  TextColumn get id => text()();
  TextColumn get baseTemplateId => text()();
  TextColumn get variantId => text().nullable()();
  TextColumn get printerId => text()();
  TextColumn get printerNameSnapshot => text()();
  TextColumn get protocolUsed => text()();
  IntColumn get copies => integer().withDefault(const Constant(1))();
  TextColumn get status => text()();
  TextColumn get errorMessage => text().nullable()();
  TextColumn get resolvedDataSnapshotJson =>
      text().withDefault(const Constant('{}'))();
  TextColumn get counterRangeUsed => text().nullable()();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get completedAt => dateTime().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

class SerialCountersTable extends Table {
  @override
  String get tableName => 'serial_counters';

  TextColumn get id => text()();
  TextColumn get key => text()();
  TextColumn get scope => text()();
  TextColumn get scopeRefId => text().nullable()();
  IntColumn get currentValue => integer().withDefault(const Constant(0))();
  IntColumn get step => integer().withDefault(const Constant(1))();
  IntColumn get padWidth => integer().withDefault(const Constant(5))();
  TextColumn get prefix => text().withDefault(const Constant(''))();
  TextColumn get suffix => text().withDefault(const Constant(''))();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}
