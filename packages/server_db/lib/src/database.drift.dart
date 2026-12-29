// dart format width=80
// ignore_for_file: type=lint
import 'package:drift/drift.dart' as i0;
import 'package:mta_server_db/src/tables.drift.dart' as i1;

abstract class $MtaServerDatabase extends i0.GeneratedDatabase {
  $MtaServerDatabase(i0.QueryExecutor e) : super(e);
  $MtaServerDatabaseManager get managers => $MtaServerDatabaseManager(this);
  late final i1.$PrintersTableTable printersTable = i1.$PrintersTableTable(
    this,
  );
  late final i1.$BaseTemplatesTableTable baseTemplatesTable = i1
      .$BaseTemplatesTableTable(this);
  late final i1.$ProductVariantsTableTable productVariantsTable = i1
      .$ProductVariantsTableTable(this);
  late final i1.$PrintJobsTableTable printJobsTable = i1.$PrintJobsTableTable(
    this,
  );
  late final i1.$SerialCountersTableTable serialCountersTable = i1
      .$SerialCountersTableTable(this);
  @override
  Iterable<i0.TableInfo<i0.Table, Object?>> get allTables =>
      allSchemaEntities.whereType<i0.TableInfo<i0.Table, Object?>>();
  @override
  List<i0.DatabaseSchemaEntity> get allSchemaEntities => [
    printersTable,
    baseTemplatesTable,
    productVariantsTable,
    printJobsTable,
    serialCountersTable,
  ];
  @override
  i0.StreamQueryUpdateRules
  get streamUpdateRules => const i0.StreamQueryUpdateRules([
    i0.WritePropagation(
      on: i0.TableUpdateQuery.onTableName(
        'printers',
        limitUpdateKind: i0.UpdateKind.delete,
      ),
      result: [i0.TableUpdate('base_templates', kind: i0.UpdateKind.update)],
    ),
    i0.WritePropagation(
      on: i0.TableUpdateQuery.onTableName(
        'base_templates',
        limitUpdateKind: i0.UpdateKind.delete,
      ),
      result: [i0.TableUpdate('product_variants', kind: i0.UpdateKind.delete)],
    ),
    i0.WritePropagation(
      on: i0.TableUpdateQuery.onTableName(
        'printers',
        limitUpdateKind: i0.UpdateKind.delete,
      ),
      result: [i0.TableUpdate('product_variants', kind: i0.UpdateKind.update)],
    ),
  ]);
}

class $MtaServerDatabaseManager {
  final $MtaServerDatabase _db;
  $MtaServerDatabaseManager(this._db);
  i1.$$PrintersTableTableTableManager get printersTable =>
      i1.$$PrintersTableTableTableManager(_db, _db.printersTable);
  i1.$$BaseTemplatesTableTableTableManager get baseTemplatesTable =>
      i1.$$BaseTemplatesTableTableTableManager(_db, _db.baseTemplatesTable);
  i1.$$ProductVariantsTableTableTableManager get productVariantsTable =>
      i1.$$ProductVariantsTableTableTableManager(_db, _db.productVariantsTable);
  i1.$$PrintJobsTableTableTableManager get printJobsTable =>
      i1.$$PrintJobsTableTableTableManager(_db, _db.printJobsTable);
  i1.$$SerialCountersTableTableTableManager get serialCountersTable =>
      i1.$$SerialCountersTableTableTableManager(_db, _db.serialCountersTable);
}
