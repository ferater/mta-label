/// Modular Drift AppDatabase supporting SQLite WAL (default) and PostgreSQL.
library;

import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';

import 'database.drift.dart';
import 'tables.dart';

@DriftDatabase(
  tables: [
    PrintersTable,
    BaseTemplatesTable,
    ProductVariantsTable,
    PrintJobsTable,
    SerialCountersTable,
  ],
)
class MtaServerDatabase extends $MtaServerDatabase {
  MtaServerDatabase(super.e);

  /// Opens a persistent SQLite database configured with WAL mode & busy timeout.
  factory MtaServerDatabase.openSqliteFile(String filePath) {
    final file = File(filePath);
    file.parent.createSync(recursive: true);
    return MtaServerDatabase(
      NativeDatabase.createInBackground(
        file,
        setup: (rawDb) {
          rawDb.execute('PRAGMA journal_mode = WAL;');
          rawDb.execute('PRAGMA busy_timeout = 5000;');
          rawDb.execute('PRAGMA foreign_keys = ON;');
        },
      ),
    );
  }

  /// Opens a clean in-memory SQLite database for fast unit/integration tests.
  factory MtaServerDatabase.inMemory() {
    return MtaServerDatabase(
      NativeDatabase.memory(
        setup: (rawDb) {
          rawDb.execute('PRAGMA foreign_keys = ON;');
        },
      ),
    );
  }

  @override
  int get schemaVersion => 6;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) async {
      await m.createAll();
    },
    onUpgrade: (m, from, to) async {
      if (from < 2) {
        await m.addColumn(
          baseTemplatesTable,
          baseTemplatesTable.defaultFieldValuesJson,
        );
      }
      if (from < 3) {
        await m.addColumn(
          productVariantsTable,
          productVariantsTable.elementOrderOverrideJson,
        );
      }
      if (from < 4) {
        await m.addColumn(
          baseTemplatesTable,
          baseTemplatesTable.counterDefaultsJson,
        );
      }
      if (from < 5) {
        await m.addColumn(
          baseTemplatesTable,
          baseTemplatesTable.computedFieldsJson,
        );
      }
      if (from < 6) {
        await m.addColumn(
          baseTemplatesTable,
          baseTemplatesTable.historyVisibleFieldsJson,
        );
      }
    },
  );
}
