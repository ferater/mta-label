// dart format width=80
// ignore_for_file: type=lint
import 'package:drift/drift.dart' as i0;
import 'package:mta_server_db/src/tables.drift.dart' as i1;
import 'package:mta_server_db/src/tables.dart' as i2;
import 'package:drift/src/runtime/query_builder/query_builder.dart' as i3;
import 'package:drift/internal/modular.dart' as i4;

typedef $$PrintersTableTableCreateCompanionBuilder =
    i1.PrintersTableCompanion Function({
      required String id,
      required String name,
      i0.Value<String> model,
      required String protocolId,
      i0.Value<String> transportType,
      i0.Value<String> host,
      i0.Value<int> port,
      i0.Value<int> dpi,
      i0.Value<int> maxWidthUm,
      i0.Value<String> textRenderMode,
      i0.Value<String?> residentUnicodeFontName,
      i0.Value<bool> isActive,
      required DateTime updatedAt,
      i0.Value<int> rowid,
    });
typedef $$PrintersTableTableUpdateCompanionBuilder =
    i1.PrintersTableCompanion Function({
      i0.Value<String> id,
      i0.Value<String> name,
      i0.Value<String> model,
      i0.Value<String> protocolId,
      i0.Value<String> transportType,
      i0.Value<String> host,
      i0.Value<int> port,
      i0.Value<int> dpi,
      i0.Value<int> maxWidthUm,
      i0.Value<String> textRenderMode,
      i0.Value<String?> residentUnicodeFontName,
      i0.Value<bool> isActive,
      i0.Value<DateTime> updatedAt,
      i0.Value<int> rowid,
    });

final class $$PrintersTableTableReferences
    extends
        i0.BaseReferences<
          i0.GeneratedDatabase,
          i1.$PrintersTableTable,
          i1.PrintersTableData
        > {
  $$PrintersTableTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static i0.MultiTypedResultKey<
    i1.$BaseTemplatesTableTable,
    List<i1.BaseTemplatesTableData>
  >
  _baseTemplatesTableRefsTable(i0.GeneratedDatabase db) =>
      i0.MultiTypedResultKey.fromTable(
        i4.ReadDatabaseContainer(
          db,
        ).resultSet<i1.$BaseTemplatesTableTable>('base_templates'),
        aliasName: 'printers__id__base_templates__default_printer_id',
      );

  i1.$$BaseTemplatesTableTableProcessedTableManager get baseTemplatesTableRefs {
    final manager = i1
        .$$BaseTemplatesTableTableTableManager(
          $_db,
          i4.ReadDatabaseContainer(
            $_db,
          ).resultSet<i1.$BaseTemplatesTableTable>('base_templates'),
        )
        .filter(
          (f) => f.defaultPrinterId.id.sqlEquals($_itemColumn<String>('id')!),
        );

    final cache = $_typedResult.readTableOrNull(
      _baseTemplatesTableRefsTable($_db),
    );
    return i0.ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static i0.MultiTypedResultKey<
    i1.$ProductVariantsTableTable,
    List<i1.ProductVariantsTableData>
  >
  _productVariantsTableRefsTable(i0.GeneratedDatabase db) =>
      i0.MultiTypedResultKey.fromTable(
        i4.ReadDatabaseContainer(
          db,
        ).resultSet<i1.$ProductVariantsTableTable>('product_variants'),
        aliasName:
            'printers__id__product_variants__default_printer_id_override',
      );

  i1.$$ProductVariantsTableTableProcessedTableManager
  get productVariantsTableRefs {
    final manager = i1
        .$$ProductVariantsTableTableTableManager(
          $_db,
          i4.ReadDatabaseContainer(
            $_db,
          ).resultSet<i1.$ProductVariantsTableTable>('product_variants'),
        )
        .filter(
          (f) => f.defaultPrinterIdOverride.id.sqlEquals(
            $_itemColumn<String>('id')!,
          ),
        );

    final cache = $_typedResult.readTableOrNull(
      _productVariantsTableRefsTable($_db),
    );
    return i0.ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$PrintersTableTableFilterComposer
    extends i0.Composer<i0.GeneratedDatabase, i1.$PrintersTableTable> {
  $$PrintersTableTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  i0.ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => i0.ColumnFilters(column),
  );

  i0.ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => i0.ColumnFilters(column),
  );

  i0.ColumnFilters<String> get model => $composableBuilder(
    column: $table.model,
    builder: (column) => i0.ColumnFilters(column),
  );

  i0.ColumnFilters<String> get protocolId => $composableBuilder(
    column: $table.protocolId,
    builder: (column) => i0.ColumnFilters(column),
  );

  i0.ColumnFilters<String> get transportType => $composableBuilder(
    column: $table.transportType,
    builder: (column) => i0.ColumnFilters(column),
  );

  i0.ColumnFilters<String> get host => $composableBuilder(
    column: $table.host,
    builder: (column) => i0.ColumnFilters(column),
  );

  i0.ColumnFilters<int> get port => $composableBuilder(
    column: $table.port,
    builder: (column) => i0.ColumnFilters(column),
  );

  i0.ColumnFilters<int> get dpi => $composableBuilder(
    column: $table.dpi,
    builder: (column) => i0.ColumnFilters(column),
  );

  i0.ColumnFilters<int> get maxWidthUm => $composableBuilder(
    column: $table.maxWidthUm,
    builder: (column) => i0.ColumnFilters(column),
  );

  i0.ColumnFilters<String> get textRenderMode => $composableBuilder(
    column: $table.textRenderMode,
    builder: (column) => i0.ColumnFilters(column),
  );

  i0.ColumnFilters<String> get residentUnicodeFontName => $composableBuilder(
    column: $table.residentUnicodeFontName,
    builder: (column) => i0.ColumnFilters(column),
  );

  i0.ColumnFilters<bool> get isActive => $composableBuilder(
    column: $table.isActive,
    builder: (column) => i0.ColumnFilters(column),
  );

  i0.ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => i0.ColumnFilters(column),
  );

  i0.Expression<bool> baseTemplatesTableRefs(
    i0.Expression<bool> Function(i1.$$BaseTemplatesTableTableFilterComposer f)
    f,
  ) {
    final i1.$$BaseTemplatesTableTableFilterComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.id,
          referencedTable: i4.ReadDatabaseContainer(
            $db,
          ).resultSet<i1.$BaseTemplatesTableTable>('base_templates'),
          getReferencedColumn: (t) => t.defaultPrinterId,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => i1.$$BaseTemplatesTableTableFilterComposer(
                $db: $db,
                $table: i4.ReadDatabaseContainer(
                  $db,
                ).resultSet<i1.$BaseTemplatesTableTable>('base_templates'),
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return f(composer);
  }

  i0.Expression<bool> productVariantsTableRefs(
    i0.Expression<bool> Function(i1.$$ProductVariantsTableTableFilterComposer f)
    f,
  ) {
    final i1.$$ProductVariantsTableTableFilterComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.id,
          referencedTable: i4.ReadDatabaseContainer(
            $db,
          ).resultSet<i1.$ProductVariantsTableTable>('product_variants'),
          getReferencedColumn: (t) => t.defaultPrinterIdOverride,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => i1.$$ProductVariantsTableTableFilterComposer(
                $db: $db,
                $table: i4.ReadDatabaseContainer(
                  $db,
                ).resultSet<i1.$ProductVariantsTableTable>('product_variants'),
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return f(composer);
  }
}

class $$PrintersTableTableOrderingComposer
    extends i0.Composer<i0.GeneratedDatabase, i1.$PrintersTableTable> {
  $$PrintersTableTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  i0.ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => i0.ColumnOrderings(column),
  );

  i0.ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => i0.ColumnOrderings(column),
  );

  i0.ColumnOrderings<String> get model => $composableBuilder(
    column: $table.model,
    builder: (column) => i0.ColumnOrderings(column),
  );

  i0.ColumnOrderings<String> get protocolId => $composableBuilder(
    column: $table.protocolId,
    builder: (column) => i0.ColumnOrderings(column),
  );

  i0.ColumnOrderings<String> get transportType => $composableBuilder(
    column: $table.transportType,
    builder: (column) => i0.ColumnOrderings(column),
  );

  i0.ColumnOrderings<String> get host => $composableBuilder(
    column: $table.host,
    builder: (column) => i0.ColumnOrderings(column),
  );

  i0.ColumnOrderings<int> get port => $composableBuilder(
    column: $table.port,
    builder: (column) => i0.ColumnOrderings(column),
  );

  i0.ColumnOrderings<int> get dpi => $composableBuilder(
    column: $table.dpi,
    builder: (column) => i0.ColumnOrderings(column),
  );

  i0.ColumnOrderings<int> get maxWidthUm => $composableBuilder(
    column: $table.maxWidthUm,
    builder: (column) => i0.ColumnOrderings(column),
  );

  i0.ColumnOrderings<String> get textRenderMode => $composableBuilder(
    column: $table.textRenderMode,
    builder: (column) => i0.ColumnOrderings(column),
  );

  i0.ColumnOrderings<String> get residentUnicodeFontName => $composableBuilder(
    column: $table.residentUnicodeFontName,
    builder: (column) => i0.ColumnOrderings(column),
  );

  i0.ColumnOrderings<bool> get isActive => $composableBuilder(
    column: $table.isActive,
    builder: (column) => i0.ColumnOrderings(column),
  );

  i0.ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => i0.ColumnOrderings(column),
  );
}

class $$PrintersTableTableAnnotationComposer
    extends i0.Composer<i0.GeneratedDatabase, i1.$PrintersTableTable> {
  $$PrintersTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  i0.GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  i0.GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  i0.GeneratedColumn<String> get model =>
      $composableBuilder(column: $table.model, builder: (column) => column);

  i0.GeneratedColumn<String> get protocolId => $composableBuilder(
    column: $table.protocolId,
    builder: (column) => column,
  );

  i0.GeneratedColumn<String> get transportType => $composableBuilder(
    column: $table.transportType,
    builder: (column) => column,
  );

  i0.GeneratedColumn<String> get host =>
      $composableBuilder(column: $table.host, builder: (column) => column);

  i0.GeneratedColumn<int> get port =>
      $composableBuilder(column: $table.port, builder: (column) => column);

  i0.GeneratedColumn<int> get dpi =>
      $composableBuilder(column: $table.dpi, builder: (column) => column);

  i0.GeneratedColumn<int> get maxWidthUm => $composableBuilder(
    column: $table.maxWidthUm,
    builder: (column) => column,
  );

  i0.GeneratedColumn<String> get textRenderMode => $composableBuilder(
    column: $table.textRenderMode,
    builder: (column) => column,
  );

  i0.GeneratedColumn<String> get residentUnicodeFontName => $composableBuilder(
    column: $table.residentUnicodeFontName,
    builder: (column) => column,
  );

  i0.GeneratedColumn<bool> get isActive =>
      $composableBuilder(column: $table.isActive, builder: (column) => column);

  i0.GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  i0.Expression<T> baseTemplatesTableRefs<T extends Object>(
    i0.Expression<T> Function(i1.$$BaseTemplatesTableTableAnnotationComposer a)
    f,
  ) {
    final i1.$$BaseTemplatesTableTableAnnotationComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.id,
          referencedTable: i4.ReadDatabaseContainer(
            $db,
          ).resultSet<i1.$BaseTemplatesTableTable>('base_templates'),
          getReferencedColumn: (t) => t.defaultPrinterId,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => i1.$$BaseTemplatesTableTableAnnotationComposer(
                $db: $db,
                $table: i4.ReadDatabaseContainer(
                  $db,
                ).resultSet<i1.$BaseTemplatesTableTable>('base_templates'),
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return f(composer);
  }

  i0.Expression<T> productVariantsTableRefs<T extends Object>(
    i0.Expression<T> Function(
      i1.$$ProductVariantsTableTableAnnotationComposer a,
    )
    f,
  ) {
    final i1.$$ProductVariantsTableTableAnnotationComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.id,
          referencedTable: i4.ReadDatabaseContainer(
            $db,
          ).resultSet<i1.$ProductVariantsTableTable>('product_variants'),
          getReferencedColumn: (t) => t.defaultPrinterIdOverride,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => i1.$$ProductVariantsTableTableAnnotationComposer(
                $db: $db,
                $table: i4.ReadDatabaseContainer(
                  $db,
                ).resultSet<i1.$ProductVariantsTableTable>('product_variants'),
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return f(composer);
  }
}

class $$PrintersTableTableTableManager
    extends
        i0.RootTableManager<
          i0.GeneratedDatabase,
          i1.$PrintersTableTable,
          i1.PrintersTableData,
          i1.$$PrintersTableTableFilterComposer,
          i1.$$PrintersTableTableOrderingComposer,
          i1.$$PrintersTableTableAnnotationComposer,
          $$PrintersTableTableCreateCompanionBuilder,
          $$PrintersTableTableUpdateCompanionBuilder,
          (i1.PrintersTableData, i1.$$PrintersTableTableReferences),
          i1.PrintersTableData,
          i0.PrefetchHooks Function({
            bool baseTemplatesTableRefs,
            bool productVariantsTableRefs,
          })
        > {
  $$PrintersTableTableTableManager(
    i0.GeneratedDatabase db,
    i1.$PrintersTableTable table,
  ) : super(
        i0.TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              i1.$$PrintersTableTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              i1.$$PrintersTableTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              i1.$$PrintersTableTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                i0.Value<String> id = const i0.Value.absent(),
                i0.Value<String> name = const i0.Value.absent(),
                i0.Value<String> model = const i0.Value.absent(),
                i0.Value<String> protocolId = const i0.Value.absent(),
                i0.Value<String> transportType = const i0.Value.absent(),
                i0.Value<String> host = const i0.Value.absent(),
                i0.Value<int> port = const i0.Value.absent(),
                i0.Value<int> dpi = const i0.Value.absent(),
                i0.Value<int> maxWidthUm = const i0.Value.absent(),
                i0.Value<String> textRenderMode = const i0.Value.absent(),
                i0.Value<String?> residentUnicodeFontName =
                    const i0.Value.absent(),
                i0.Value<bool> isActive = const i0.Value.absent(),
                i0.Value<DateTime> updatedAt = const i0.Value.absent(),
                i0.Value<int> rowid = const i0.Value.absent(),
              }) => i1.PrintersTableCompanion(
                id: id,
                name: name,
                model: model,
                protocolId: protocolId,
                transportType: transportType,
                host: host,
                port: port,
                dpi: dpi,
                maxWidthUm: maxWidthUm,
                textRenderMode: textRenderMode,
                residentUnicodeFontName: residentUnicodeFontName,
                isActive: isActive,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String name,
                i0.Value<String> model = const i0.Value.absent(),
                required String protocolId,
                i0.Value<String> transportType = const i0.Value.absent(),
                i0.Value<String> host = const i0.Value.absent(),
                i0.Value<int> port = const i0.Value.absent(),
                i0.Value<int> dpi = const i0.Value.absent(),
                i0.Value<int> maxWidthUm = const i0.Value.absent(),
                i0.Value<String> textRenderMode = const i0.Value.absent(),
                i0.Value<String?> residentUnicodeFontName =
                    const i0.Value.absent(),
                i0.Value<bool> isActive = const i0.Value.absent(),
                required DateTime updatedAt,
                i0.Value<int> rowid = const i0.Value.absent(),
              }) => i1.PrintersTableCompanion.insert(
                id: id,
                name: name,
                model: model,
                protocolId: protocolId,
                transportType: transportType,
                host: host,
                port: port,
                dpi: dpi,
                maxWidthUm: maxWidthUm,
                textRenderMode: textRenderMode,
                residentUnicodeFontName: residentUnicodeFontName,
                isActive: isActive,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<i1.$PrintersTableTable, i1.PrintersTableData>(
                    table,
                  ),
                  i1.$$PrintersTableTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({
                baseTemplatesTableRefs = false,
                productVariantsTableRefs = false,
              }) {
                return i0.PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (baseTemplatesTableRefs)
                      i4.ReadDatabaseContainer(
                        db,
                      ).resultSet<i1.$BaseTemplatesTableTable>(
                        'base_templates',
                      ),
                    if (productVariantsTableRefs)
                      i4.ReadDatabaseContainer(
                        db,
                      ).resultSet<i1.$ProductVariantsTableTable>(
                        'product_variants',
                      ),
                  ],
                  addJoins: null,
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (baseTemplatesTableRefs)
                        await i0.$_getPrefetchedDataByColumns<
                          i1.PrintersTableData,
                          i1.$PrintersTableTable,
                          i1.BaseTemplatesTableData,
                          i1.$BaseTemplatesTableTable
                        >(
                          currentTable: table,
                          referencedTable: i1.$$PrintersTableTableReferences
                              ._baseTemplatesTableRefsTable(db),
                          managerFromTypedResult: (p0) => i1
                              .$$PrintersTableTableReferences(db, table, p0)
                              .baseTemplatesTableRefs,
                          currentColumn: 'id',
                          referencedColumn: 'default_printer_id',
                          typedResults: items,
                        ),
                      if (productVariantsTableRefs)
                        await i0.$_getPrefetchedDataByColumns<
                          i1.PrintersTableData,
                          i1.$PrintersTableTable,
                          i1.ProductVariantsTableData,
                          i1.$ProductVariantsTableTable
                        >(
                          currentTable: table,
                          referencedTable: i1.$$PrintersTableTableReferences
                              ._productVariantsTableRefsTable(db),
                          managerFromTypedResult: (p0) => i1
                              .$$PrintersTableTableReferences(db, table, p0)
                              .productVariantsTableRefs,
                          currentColumn: 'id',
                          referencedColumn: 'default_printer_id_override',
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $$PrintersTableTableProcessedTableManager =
    i0.ProcessedTableManager<
      i0.GeneratedDatabase,
      i1.$PrintersTableTable,
      i1.PrintersTableData,
      i1.$$PrintersTableTableFilterComposer,
      i1.$$PrintersTableTableOrderingComposer,
      i1.$$PrintersTableTableAnnotationComposer,
      $$PrintersTableTableCreateCompanionBuilder,
      $$PrintersTableTableUpdateCompanionBuilder,
      (i1.PrintersTableData, i1.$$PrintersTableTableReferences),
      i1.PrintersTableData,
      i0.PrefetchHooks Function({
        bool baseTemplatesTableRefs,
        bool productVariantsTableRefs,
      })
    >;
typedef $$BaseTemplatesTableTableCreateCompanionBuilder =
    i1.BaseTemplatesTableCompanion Function({
      required String id,
      required String name,
      i0.Value<String> description,
      i0.Value<String?> defaultPrinterId,
      required String mediaSpecJson,
      required String elementsJson,
      required String elementOrderJson,
      i0.Value<String> defaultFieldValuesJson,
      i0.Value<String> counterDefaultsJson,
      i0.Value<String> computedFieldsJson,
      i0.Value<String> historyVisibleFieldsJson,
      i0.Value<int> version,
      required DateTime createdAt,
      required DateTime updatedAt,
      i0.Value<int> rowid,
    });
typedef $$BaseTemplatesTableTableUpdateCompanionBuilder =
    i1.BaseTemplatesTableCompanion Function({
      i0.Value<String> id,
      i0.Value<String> name,
      i0.Value<String> description,
      i0.Value<String?> defaultPrinterId,
      i0.Value<String> mediaSpecJson,
      i0.Value<String> elementsJson,
      i0.Value<String> elementOrderJson,
      i0.Value<String> defaultFieldValuesJson,
      i0.Value<String> counterDefaultsJson,
      i0.Value<String> computedFieldsJson,
      i0.Value<String> historyVisibleFieldsJson,
      i0.Value<int> version,
      i0.Value<DateTime> createdAt,
      i0.Value<DateTime> updatedAt,
      i0.Value<int> rowid,
    });

final class $$BaseTemplatesTableTableReferences
    extends
        i0.BaseReferences<
          i0.GeneratedDatabase,
          i1.$BaseTemplatesTableTable,
          i1.BaseTemplatesTableData
        > {
  $$BaseTemplatesTableTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static i1.$PrintersTableTable _defaultPrinterIdTable(
    i0.GeneratedDatabase db,
  ) => i4.ReadDatabaseContainer(db)
      .resultSet<i1.$PrintersTableTable>('printers')
      .createAlias('base_templates__default_printer_id__printers__id');

  i1.$$PrintersTableTableProcessedTableManager? get defaultPrinterId {
    final $_column = $_itemColumn<String>('default_printer_id');
    if ($_column == null) return null;
    final manager = i1
        .$$PrintersTableTableTableManager(
          $_db,
          i4.ReadDatabaseContainer(
            $_db,
          ).resultSet<i1.$PrintersTableTable>('printers'),
        )
        .filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_defaultPrinterIdTable($_db));
    if (item == null) return manager;
    return i0.ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static i0.MultiTypedResultKey<
    i1.$ProductVariantsTableTable,
    List<i1.ProductVariantsTableData>
  >
  _productVariantsTableRefsTable(i0.GeneratedDatabase db) =>
      i0.MultiTypedResultKey.fromTable(
        i4.ReadDatabaseContainer(
          db,
        ).resultSet<i1.$ProductVariantsTableTable>('product_variants'),
        aliasName: 'base_templates__id__product_variants__base_template_id',
      );

  i1.$$ProductVariantsTableTableProcessedTableManager
  get productVariantsTableRefs {
    final manager = i1
        .$$ProductVariantsTableTableTableManager(
          $_db,
          i4.ReadDatabaseContainer(
            $_db,
          ).resultSet<i1.$ProductVariantsTableTable>('product_variants'),
        )
        .filter(
          (f) => f.baseTemplateId.id.sqlEquals($_itemColumn<String>('id')!),
        );

    final cache = $_typedResult.readTableOrNull(
      _productVariantsTableRefsTable($_db),
    );
    return i0.ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$BaseTemplatesTableTableFilterComposer
    extends i0.Composer<i0.GeneratedDatabase, i1.$BaseTemplatesTableTable> {
  $$BaseTemplatesTableTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  i0.ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => i0.ColumnFilters(column),
  );

  i0.ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => i0.ColumnFilters(column),
  );

  i0.ColumnFilters<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => i0.ColumnFilters(column),
  );

  i0.ColumnFilters<String> get mediaSpecJson => $composableBuilder(
    column: $table.mediaSpecJson,
    builder: (column) => i0.ColumnFilters(column),
  );

  i0.ColumnFilters<String> get elementsJson => $composableBuilder(
    column: $table.elementsJson,
    builder: (column) => i0.ColumnFilters(column),
  );

  i0.ColumnFilters<String> get elementOrderJson => $composableBuilder(
    column: $table.elementOrderJson,
    builder: (column) => i0.ColumnFilters(column),
  );

  i0.ColumnFilters<String> get defaultFieldValuesJson => $composableBuilder(
    column: $table.defaultFieldValuesJson,
    builder: (column) => i0.ColumnFilters(column),
  );

  i0.ColumnFilters<String> get counterDefaultsJson => $composableBuilder(
    column: $table.counterDefaultsJson,
    builder: (column) => i0.ColumnFilters(column),
  );

  i0.ColumnFilters<String> get computedFieldsJson => $composableBuilder(
    column: $table.computedFieldsJson,
    builder: (column) => i0.ColumnFilters(column),
  );

  i0.ColumnFilters<String> get historyVisibleFieldsJson => $composableBuilder(
    column: $table.historyVisibleFieldsJson,
    builder: (column) => i0.ColumnFilters(column),
  );

  i0.ColumnFilters<int> get version => $composableBuilder(
    column: $table.version,
    builder: (column) => i0.ColumnFilters(column),
  );

  i0.ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => i0.ColumnFilters(column),
  );

  i0.ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => i0.ColumnFilters(column),
  );

  i1.$$PrintersTableTableFilterComposer get defaultPrinterId {
    final i1.$$PrintersTableTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.defaultPrinterId,
      referencedTable: i4.ReadDatabaseContainer(
        $db,
      ).resultSet<i1.$PrintersTableTable>('printers'),
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => i1.$$PrintersTableTableFilterComposer(
            $db: $db,
            $table: i4.ReadDatabaseContainer(
              $db,
            ).resultSet<i1.$PrintersTableTable>('printers'),
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  i0.Expression<bool> productVariantsTableRefs(
    i0.Expression<bool> Function(i1.$$ProductVariantsTableTableFilterComposer f)
    f,
  ) {
    final i1.$$ProductVariantsTableTableFilterComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.id,
          referencedTable: i4.ReadDatabaseContainer(
            $db,
          ).resultSet<i1.$ProductVariantsTableTable>('product_variants'),
          getReferencedColumn: (t) => t.baseTemplateId,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => i1.$$ProductVariantsTableTableFilterComposer(
                $db: $db,
                $table: i4.ReadDatabaseContainer(
                  $db,
                ).resultSet<i1.$ProductVariantsTableTable>('product_variants'),
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return f(composer);
  }
}

class $$BaseTemplatesTableTableOrderingComposer
    extends i0.Composer<i0.GeneratedDatabase, i1.$BaseTemplatesTableTable> {
  $$BaseTemplatesTableTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  i0.ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => i0.ColumnOrderings(column),
  );

  i0.ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => i0.ColumnOrderings(column),
  );

  i0.ColumnOrderings<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => i0.ColumnOrderings(column),
  );

  i0.ColumnOrderings<String> get mediaSpecJson => $composableBuilder(
    column: $table.mediaSpecJson,
    builder: (column) => i0.ColumnOrderings(column),
  );

  i0.ColumnOrderings<String> get elementsJson => $composableBuilder(
    column: $table.elementsJson,
    builder: (column) => i0.ColumnOrderings(column),
  );

  i0.ColumnOrderings<String> get elementOrderJson => $composableBuilder(
    column: $table.elementOrderJson,
    builder: (column) => i0.ColumnOrderings(column),
  );

  i0.ColumnOrderings<String> get defaultFieldValuesJson => $composableBuilder(
    column: $table.defaultFieldValuesJson,
    builder: (column) => i0.ColumnOrderings(column),
  );

  i0.ColumnOrderings<String> get counterDefaultsJson => $composableBuilder(
    column: $table.counterDefaultsJson,
    builder: (column) => i0.ColumnOrderings(column),
  );

  i0.ColumnOrderings<String> get computedFieldsJson => $composableBuilder(
    column: $table.computedFieldsJson,
    builder: (column) => i0.ColumnOrderings(column),
  );

  i0.ColumnOrderings<String> get historyVisibleFieldsJson => $composableBuilder(
    column: $table.historyVisibleFieldsJson,
    builder: (column) => i0.ColumnOrderings(column),
  );

  i0.ColumnOrderings<int> get version => $composableBuilder(
    column: $table.version,
    builder: (column) => i0.ColumnOrderings(column),
  );

  i0.ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => i0.ColumnOrderings(column),
  );

  i0.ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => i0.ColumnOrderings(column),
  );

  i1.$$PrintersTableTableOrderingComposer get defaultPrinterId {
    final i1.$$PrintersTableTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.defaultPrinterId,
      referencedTable: i4.ReadDatabaseContainer(
        $db,
      ).resultSet<i1.$PrintersTableTable>('printers'),
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => i1.$$PrintersTableTableOrderingComposer(
            $db: $db,
            $table: i4.ReadDatabaseContainer(
              $db,
            ).resultSet<i1.$PrintersTableTable>('printers'),
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$BaseTemplatesTableTableAnnotationComposer
    extends i0.Composer<i0.GeneratedDatabase, i1.$BaseTemplatesTableTable> {
  $$BaseTemplatesTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  i0.GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  i0.GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  i0.GeneratedColumn<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => column,
  );

  i0.GeneratedColumn<String> get mediaSpecJson => $composableBuilder(
    column: $table.mediaSpecJson,
    builder: (column) => column,
  );

  i0.GeneratedColumn<String> get elementsJson => $composableBuilder(
    column: $table.elementsJson,
    builder: (column) => column,
  );

  i0.GeneratedColumn<String> get elementOrderJson => $composableBuilder(
    column: $table.elementOrderJson,
    builder: (column) => column,
  );

  i0.GeneratedColumn<String> get defaultFieldValuesJson => $composableBuilder(
    column: $table.defaultFieldValuesJson,
    builder: (column) => column,
  );

  i0.GeneratedColumn<String> get counterDefaultsJson => $composableBuilder(
    column: $table.counterDefaultsJson,
    builder: (column) => column,
  );

  i0.GeneratedColumn<String> get computedFieldsJson => $composableBuilder(
    column: $table.computedFieldsJson,
    builder: (column) => column,
  );

  i0.GeneratedColumn<String> get historyVisibleFieldsJson => $composableBuilder(
    column: $table.historyVisibleFieldsJson,
    builder: (column) => column,
  );

  i0.GeneratedColumn<int> get version =>
      $composableBuilder(column: $table.version, builder: (column) => column);

  i0.GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  i0.GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  i1.$$PrintersTableTableAnnotationComposer get defaultPrinterId {
    final i1.$$PrintersTableTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.defaultPrinterId,
      referencedTable: i4.ReadDatabaseContainer(
        $db,
      ).resultSet<i1.$PrintersTableTable>('printers'),
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => i1.$$PrintersTableTableAnnotationComposer(
            $db: $db,
            $table: i4.ReadDatabaseContainer(
              $db,
            ).resultSet<i1.$PrintersTableTable>('printers'),
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  i0.Expression<T> productVariantsTableRefs<T extends Object>(
    i0.Expression<T> Function(
      i1.$$ProductVariantsTableTableAnnotationComposer a,
    )
    f,
  ) {
    final i1.$$ProductVariantsTableTableAnnotationComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.id,
          referencedTable: i4.ReadDatabaseContainer(
            $db,
          ).resultSet<i1.$ProductVariantsTableTable>('product_variants'),
          getReferencedColumn: (t) => t.baseTemplateId,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => i1.$$ProductVariantsTableTableAnnotationComposer(
                $db: $db,
                $table: i4.ReadDatabaseContainer(
                  $db,
                ).resultSet<i1.$ProductVariantsTableTable>('product_variants'),
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return f(composer);
  }
}

class $$BaseTemplatesTableTableTableManager
    extends
        i0.RootTableManager<
          i0.GeneratedDatabase,
          i1.$BaseTemplatesTableTable,
          i1.BaseTemplatesTableData,
          i1.$$BaseTemplatesTableTableFilterComposer,
          i1.$$BaseTemplatesTableTableOrderingComposer,
          i1.$$BaseTemplatesTableTableAnnotationComposer,
          $$BaseTemplatesTableTableCreateCompanionBuilder,
          $$BaseTemplatesTableTableUpdateCompanionBuilder,
          (i1.BaseTemplatesTableData, i1.$$BaseTemplatesTableTableReferences),
          i1.BaseTemplatesTableData,
          i0.PrefetchHooks Function({
            bool defaultPrinterId,
            bool productVariantsTableRefs,
          })
        > {
  $$BaseTemplatesTableTableTableManager(
    i0.GeneratedDatabase db,
    i1.$BaseTemplatesTableTable table,
  ) : super(
        i0.TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => i1
              .$$BaseTemplatesTableTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              i1.$$BaseTemplatesTableTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              i1.$$BaseTemplatesTableTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                i0.Value<String> id = const i0.Value.absent(),
                i0.Value<String> name = const i0.Value.absent(),
                i0.Value<String> description = const i0.Value.absent(),
                i0.Value<String?> defaultPrinterId = const i0.Value.absent(),
                i0.Value<String> mediaSpecJson = const i0.Value.absent(),
                i0.Value<String> elementsJson = const i0.Value.absent(),
                i0.Value<String> elementOrderJson = const i0.Value.absent(),
                i0.Value<String> defaultFieldValuesJson =
                    const i0.Value.absent(),
                i0.Value<String> counterDefaultsJson = const i0.Value.absent(),
                i0.Value<String> computedFieldsJson = const i0.Value.absent(),
                i0.Value<String> historyVisibleFieldsJson =
                    const i0.Value.absent(),
                i0.Value<int> version = const i0.Value.absent(),
                i0.Value<DateTime> createdAt = const i0.Value.absent(),
                i0.Value<DateTime> updatedAt = const i0.Value.absent(),
                i0.Value<int> rowid = const i0.Value.absent(),
              }) => i1.BaseTemplatesTableCompanion(
                id: id,
                name: name,
                description: description,
                defaultPrinterId: defaultPrinterId,
                mediaSpecJson: mediaSpecJson,
                elementsJson: elementsJson,
                elementOrderJson: elementOrderJson,
                defaultFieldValuesJson: defaultFieldValuesJson,
                counterDefaultsJson: counterDefaultsJson,
                computedFieldsJson: computedFieldsJson,
                historyVisibleFieldsJson: historyVisibleFieldsJson,
                version: version,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String name,
                i0.Value<String> description = const i0.Value.absent(),
                i0.Value<String?> defaultPrinterId = const i0.Value.absent(),
                required String mediaSpecJson,
                required String elementsJson,
                required String elementOrderJson,
                i0.Value<String> defaultFieldValuesJson =
                    const i0.Value.absent(),
                i0.Value<String> counterDefaultsJson = const i0.Value.absent(),
                i0.Value<String> computedFieldsJson = const i0.Value.absent(),
                i0.Value<String> historyVisibleFieldsJson =
                    const i0.Value.absent(),
                i0.Value<int> version = const i0.Value.absent(),
                required DateTime createdAt,
                required DateTime updatedAt,
                i0.Value<int> rowid = const i0.Value.absent(),
              }) => i1.BaseTemplatesTableCompanion.insert(
                id: id,
                name: name,
                description: description,
                defaultPrinterId: defaultPrinterId,
                mediaSpecJson: mediaSpecJson,
                elementsJson: elementsJson,
                elementOrderJson: elementOrderJson,
                defaultFieldValuesJson: defaultFieldValuesJson,
                counterDefaultsJson: counterDefaultsJson,
                computedFieldsJson: computedFieldsJson,
                historyVisibleFieldsJson: historyVisibleFieldsJson,
                version: version,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<
                    i1.$BaseTemplatesTableTable,
                    i1.BaseTemplatesTableData
                  >(table),
                  i1.$$BaseTemplatesTableTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({defaultPrinterId = false, productVariantsTableRefs = false}) {
                return i0.PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (productVariantsTableRefs)
                      i4.ReadDatabaseContainer(
                        db,
                      ).resultSet<i1.$ProductVariantsTableTable>(
                        'product_variants',
                      ),
                  ],
                  addJoins:
                      <
                        T extends i0.TableManagerState<
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic
                        >
                      >(state) {
                        if (defaultPrinterId) {
                          state =
                              state.withJoin(
                                    currentTable: table,
                                    currentColumn: table.defaultPrinterId,
                                    referencedTable: i1
                                        .$$BaseTemplatesTableTableReferences
                                        ._defaultPrinterIdTable(db),
                                    referencedColumn: i1
                                        .$$BaseTemplatesTableTableReferences
                                        ._defaultPrinterIdTable(db)
                                        .id,
                                  )
                                  as T;
                        }

                        return state;
                      },
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (productVariantsTableRefs)
                        await i0.$_getPrefetchedDataByColumns<
                          i1.BaseTemplatesTableData,
                          i1.$BaseTemplatesTableTable,
                          i1.ProductVariantsTableData,
                          i1.$ProductVariantsTableTable
                        >(
                          currentTable: table,
                          referencedTable: i1
                              .$$BaseTemplatesTableTableReferences
                              ._productVariantsTableRefsTable(db),
                          managerFromTypedResult: (p0) => i1
                              .$$BaseTemplatesTableTableReferences(
                                db,
                                table,
                                p0,
                              )
                              .productVariantsTableRefs,
                          currentColumn: 'id',
                          referencedColumn: 'base_template_id',
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $$BaseTemplatesTableTableProcessedTableManager =
    i0.ProcessedTableManager<
      i0.GeneratedDatabase,
      i1.$BaseTemplatesTableTable,
      i1.BaseTemplatesTableData,
      i1.$$BaseTemplatesTableTableFilterComposer,
      i1.$$BaseTemplatesTableTableOrderingComposer,
      i1.$$BaseTemplatesTableTableAnnotationComposer,
      $$BaseTemplatesTableTableCreateCompanionBuilder,
      $$BaseTemplatesTableTableUpdateCompanionBuilder,
      (i1.BaseTemplatesTableData, i1.$$BaseTemplatesTableTableReferences),
      i1.BaseTemplatesTableData,
      i0.PrefetchHooks Function({
        bool defaultPrinterId,
        bool productVariantsTableRefs,
      })
    >;
typedef $$ProductVariantsTableTableCreateCompanionBuilder =
    i1.ProductVariantsTableCompanion Function({
      required String id,
      required String baseTemplateId,
      required String sku,
      required String name,
      i0.Value<String?> defaultPrinterIdOverride,
      i0.Value<String> fieldValuesJson,
      i0.Value<String> overridesJson,
      i0.Value<String> hiddenElementIdsJson,
      i0.Value<String> addedElementsJson,
      i0.Value<String?> elementOrderOverrideJson,
      i0.Value<int> version,
      required DateTime createdAt,
      required DateTime updatedAt,
      i0.Value<int> rowid,
    });
typedef $$ProductVariantsTableTableUpdateCompanionBuilder =
    i1.ProductVariantsTableCompanion Function({
      i0.Value<String> id,
      i0.Value<String> baseTemplateId,
      i0.Value<String> sku,
      i0.Value<String> name,
      i0.Value<String?> defaultPrinterIdOverride,
      i0.Value<String> fieldValuesJson,
      i0.Value<String> overridesJson,
      i0.Value<String> hiddenElementIdsJson,
      i0.Value<String> addedElementsJson,
      i0.Value<String?> elementOrderOverrideJson,
      i0.Value<int> version,
      i0.Value<DateTime> createdAt,
      i0.Value<DateTime> updatedAt,
      i0.Value<int> rowid,
    });

final class $$ProductVariantsTableTableReferences
    extends
        i0.BaseReferences<
          i0.GeneratedDatabase,
          i1.$ProductVariantsTableTable,
          i1.ProductVariantsTableData
        > {
  $$ProductVariantsTableTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static i1.$BaseTemplatesTableTable _baseTemplateIdTable(
    i0.GeneratedDatabase db,
  ) => i4.ReadDatabaseContainer(db)
      .resultSet<i1.$BaseTemplatesTableTable>('base_templates')
      .createAlias('product_variants__base_template_id__base_templates__id');

  i1.$$BaseTemplatesTableTableProcessedTableManager get baseTemplateId {
    final $_column = $_itemColumn<String>('base_template_id')!;

    final manager = i1
        .$$BaseTemplatesTableTableTableManager(
          $_db,
          i4.ReadDatabaseContainer(
            $_db,
          ).resultSet<i1.$BaseTemplatesTableTable>('base_templates'),
        )
        .filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_baseTemplateIdTable($_db));
    if (item == null) return manager;
    return i0.ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static i1.$PrintersTableTable _defaultPrinterIdOverrideTable(
    i0.GeneratedDatabase db,
  ) => i4.ReadDatabaseContainer(db)
      .resultSet<i1.$PrintersTableTable>('printers')
      .createAlias(
        'product_variants__default_printer_id_override__printers__id',
      );

  i1.$$PrintersTableTableProcessedTableManager? get defaultPrinterIdOverride {
    final $_column = $_itemColumn<String>('default_printer_id_override');
    if ($_column == null) return null;
    final manager = i1
        .$$PrintersTableTableTableManager(
          $_db,
          i4.ReadDatabaseContainer(
            $_db,
          ).resultSet<i1.$PrintersTableTable>('printers'),
        )
        .filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(
      _defaultPrinterIdOverrideTable($_db),
    );
    if (item == null) return manager;
    return i0.ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$ProductVariantsTableTableFilterComposer
    extends i0.Composer<i0.GeneratedDatabase, i1.$ProductVariantsTableTable> {
  $$ProductVariantsTableTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  i0.ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => i0.ColumnFilters(column),
  );

  i0.ColumnFilters<String> get sku => $composableBuilder(
    column: $table.sku,
    builder: (column) => i0.ColumnFilters(column),
  );

  i0.ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => i0.ColumnFilters(column),
  );

  i0.ColumnFilters<String> get fieldValuesJson => $composableBuilder(
    column: $table.fieldValuesJson,
    builder: (column) => i0.ColumnFilters(column),
  );

  i0.ColumnFilters<String> get overridesJson => $composableBuilder(
    column: $table.overridesJson,
    builder: (column) => i0.ColumnFilters(column),
  );

  i0.ColumnFilters<String> get hiddenElementIdsJson => $composableBuilder(
    column: $table.hiddenElementIdsJson,
    builder: (column) => i0.ColumnFilters(column),
  );

  i0.ColumnFilters<String> get addedElementsJson => $composableBuilder(
    column: $table.addedElementsJson,
    builder: (column) => i0.ColumnFilters(column),
  );

  i0.ColumnFilters<String> get elementOrderOverrideJson => $composableBuilder(
    column: $table.elementOrderOverrideJson,
    builder: (column) => i0.ColumnFilters(column),
  );

  i0.ColumnFilters<int> get version => $composableBuilder(
    column: $table.version,
    builder: (column) => i0.ColumnFilters(column),
  );

  i0.ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => i0.ColumnFilters(column),
  );

  i0.ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => i0.ColumnFilters(column),
  );

  i1.$$BaseTemplatesTableTableFilterComposer get baseTemplateId {
    final i1.$$BaseTemplatesTableTableFilterComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.baseTemplateId,
          referencedTable: i4.ReadDatabaseContainer(
            $db,
          ).resultSet<i1.$BaseTemplatesTableTable>('base_templates'),
          getReferencedColumn: (t) => t.id,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => i1.$$BaseTemplatesTableTableFilterComposer(
                $db: $db,
                $table: i4.ReadDatabaseContainer(
                  $db,
                ).resultSet<i1.$BaseTemplatesTableTable>('base_templates'),
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return composer;
  }

  i1.$$PrintersTableTableFilterComposer get defaultPrinterIdOverride {
    final i1.$$PrintersTableTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.defaultPrinterIdOverride,
      referencedTable: i4.ReadDatabaseContainer(
        $db,
      ).resultSet<i1.$PrintersTableTable>('printers'),
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => i1.$$PrintersTableTableFilterComposer(
            $db: $db,
            $table: i4.ReadDatabaseContainer(
              $db,
            ).resultSet<i1.$PrintersTableTable>('printers'),
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ProductVariantsTableTableOrderingComposer
    extends i0.Composer<i0.GeneratedDatabase, i1.$ProductVariantsTableTable> {
  $$ProductVariantsTableTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  i0.ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => i0.ColumnOrderings(column),
  );

  i0.ColumnOrderings<String> get sku => $composableBuilder(
    column: $table.sku,
    builder: (column) => i0.ColumnOrderings(column),
  );

  i0.ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => i0.ColumnOrderings(column),
  );

  i0.ColumnOrderings<String> get fieldValuesJson => $composableBuilder(
    column: $table.fieldValuesJson,
    builder: (column) => i0.ColumnOrderings(column),
  );

  i0.ColumnOrderings<String> get overridesJson => $composableBuilder(
    column: $table.overridesJson,
    builder: (column) => i0.ColumnOrderings(column),
  );

  i0.ColumnOrderings<String> get hiddenElementIdsJson => $composableBuilder(
    column: $table.hiddenElementIdsJson,
    builder: (column) => i0.ColumnOrderings(column),
  );

  i0.ColumnOrderings<String> get addedElementsJson => $composableBuilder(
    column: $table.addedElementsJson,
    builder: (column) => i0.ColumnOrderings(column),
  );

  i0.ColumnOrderings<String> get elementOrderOverrideJson => $composableBuilder(
    column: $table.elementOrderOverrideJson,
    builder: (column) => i0.ColumnOrderings(column),
  );

  i0.ColumnOrderings<int> get version => $composableBuilder(
    column: $table.version,
    builder: (column) => i0.ColumnOrderings(column),
  );

  i0.ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => i0.ColumnOrderings(column),
  );

  i0.ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => i0.ColumnOrderings(column),
  );

  i1.$$BaseTemplatesTableTableOrderingComposer get baseTemplateId {
    final i1.$$BaseTemplatesTableTableOrderingComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.baseTemplateId,
          referencedTable: i4.ReadDatabaseContainer(
            $db,
          ).resultSet<i1.$BaseTemplatesTableTable>('base_templates'),
          getReferencedColumn: (t) => t.id,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => i1.$$BaseTemplatesTableTableOrderingComposer(
                $db: $db,
                $table: i4.ReadDatabaseContainer(
                  $db,
                ).resultSet<i1.$BaseTemplatesTableTable>('base_templates'),
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return composer;
  }

  i1.$$PrintersTableTableOrderingComposer get defaultPrinterIdOverride {
    final i1.$$PrintersTableTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.defaultPrinterIdOverride,
      referencedTable: i4.ReadDatabaseContainer(
        $db,
      ).resultSet<i1.$PrintersTableTable>('printers'),
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => i1.$$PrintersTableTableOrderingComposer(
            $db: $db,
            $table: i4.ReadDatabaseContainer(
              $db,
            ).resultSet<i1.$PrintersTableTable>('printers'),
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ProductVariantsTableTableAnnotationComposer
    extends i0.Composer<i0.GeneratedDatabase, i1.$ProductVariantsTableTable> {
  $$ProductVariantsTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  i0.GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  i0.GeneratedColumn<String> get sku =>
      $composableBuilder(column: $table.sku, builder: (column) => column);

  i0.GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  i0.GeneratedColumn<String> get fieldValuesJson => $composableBuilder(
    column: $table.fieldValuesJson,
    builder: (column) => column,
  );

  i0.GeneratedColumn<String> get overridesJson => $composableBuilder(
    column: $table.overridesJson,
    builder: (column) => column,
  );

  i0.GeneratedColumn<String> get hiddenElementIdsJson => $composableBuilder(
    column: $table.hiddenElementIdsJson,
    builder: (column) => column,
  );

  i0.GeneratedColumn<String> get addedElementsJson => $composableBuilder(
    column: $table.addedElementsJson,
    builder: (column) => column,
  );

  i0.GeneratedColumn<String> get elementOrderOverrideJson => $composableBuilder(
    column: $table.elementOrderOverrideJson,
    builder: (column) => column,
  );

  i0.GeneratedColumn<int> get version =>
      $composableBuilder(column: $table.version, builder: (column) => column);

  i0.GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  i0.GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  i1.$$BaseTemplatesTableTableAnnotationComposer get baseTemplateId {
    final i1.$$BaseTemplatesTableTableAnnotationComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.baseTemplateId,
          referencedTable: i4.ReadDatabaseContainer(
            $db,
          ).resultSet<i1.$BaseTemplatesTableTable>('base_templates'),
          getReferencedColumn: (t) => t.id,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => i1.$$BaseTemplatesTableTableAnnotationComposer(
                $db: $db,
                $table: i4.ReadDatabaseContainer(
                  $db,
                ).resultSet<i1.$BaseTemplatesTableTable>('base_templates'),
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return composer;
  }

  i1.$$PrintersTableTableAnnotationComposer get defaultPrinterIdOverride {
    final i1.$$PrintersTableTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.defaultPrinterIdOverride,
      referencedTable: i4.ReadDatabaseContainer(
        $db,
      ).resultSet<i1.$PrintersTableTable>('printers'),
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => i1.$$PrintersTableTableAnnotationComposer(
            $db: $db,
            $table: i4.ReadDatabaseContainer(
              $db,
            ).resultSet<i1.$PrintersTableTable>('printers'),
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ProductVariantsTableTableTableManager
    extends
        i0.RootTableManager<
          i0.GeneratedDatabase,
          i1.$ProductVariantsTableTable,
          i1.ProductVariantsTableData,
          i1.$$ProductVariantsTableTableFilterComposer,
          i1.$$ProductVariantsTableTableOrderingComposer,
          i1.$$ProductVariantsTableTableAnnotationComposer,
          $$ProductVariantsTableTableCreateCompanionBuilder,
          $$ProductVariantsTableTableUpdateCompanionBuilder,
          (
            i1.ProductVariantsTableData,
            i1.$$ProductVariantsTableTableReferences,
          ),
          i1.ProductVariantsTableData,
          i0.PrefetchHooks Function({
            bool baseTemplateId,
            bool defaultPrinterIdOverride,
          })
        > {
  $$ProductVariantsTableTableTableManager(
    i0.GeneratedDatabase db,
    i1.$ProductVariantsTableTable table,
  ) : super(
        i0.TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              i1.$$ProductVariantsTableTableFilterComposer(
                $db: db,
                $table: table,
              ),
          createOrderingComposer: () =>
              i1.$$ProductVariantsTableTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              i1.$$ProductVariantsTableTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                i0.Value<String> id = const i0.Value.absent(),
                i0.Value<String> baseTemplateId = const i0.Value.absent(),
                i0.Value<String> sku = const i0.Value.absent(),
                i0.Value<String> name = const i0.Value.absent(),
                i0.Value<String?> defaultPrinterIdOverride =
                    const i0.Value.absent(),
                i0.Value<String> fieldValuesJson = const i0.Value.absent(),
                i0.Value<String> overridesJson = const i0.Value.absent(),
                i0.Value<String> hiddenElementIdsJson = const i0.Value.absent(),
                i0.Value<String> addedElementsJson = const i0.Value.absent(),
                i0.Value<String?> elementOrderOverrideJson =
                    const i0.Value.absent(),
                i0.Value<int> version = const i0.Value.absent(),
                i0.Value<DateTime> createdAt = const i0.Value.absent(),
                i0.Value<DateTime> updatedAt = const i0.Value.absent(),
                i0.Value<int> rowid = const i0.Value.absent(),
              }) => i1.ProductVariantsTableCompanion(
                id: id,
                baseTemplateId: baseTemplateId,
                sku: sku,
                name: name,
                defaultPrinterIdOverride: defaultPrinterIdOverride,
                fieldValuesJson: fieldValuesJson,
                overridesJson: overridesJson,
                hiddenElementIdsJson: hiddenElementIdsJson,
                addedElementsJson: addedElementsJson,
                elementOrderOverrideJson: elementOrderOverrideJson,
                version: version,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String baseTemplateId,
                required String sku,
                required String name,
                i0.Value<String?> defaultPrinterIdOverride =
                    const i0.Value.absent(),
                i0.Value<String> fieldValuesJson = const i0.Value.absent(),
                i0.Value<String> overridesJson = const i0.Value.absent(),
                i0.Value<String> hiddenElementIdsJson = const i0.Value.absent(),
                i0.Value<String> addedElementsJson = const i0.Value.absent(),
                i0.Value<String?> elementOrderOverrideJson =
                    const i0.Value.absent(),
                i0.Value<int> version = const i0.Value.absent(),
                required DateTime createdAt,
                required DateTime updatedAt,
                i0.Value<int> rowid = const i0.Value.absent(),
              }) => i1.ProductVariantsTableCompanion.insert(
                id: id,
                baseTemplateId: baseTemplateId,
                sku: sku,
                name: name,
                defaultPrinterIdOverride: defaultPrinterIdOverride,
                fieldValuesJson: fieldValuesJson,
                overridesJson: overridesJson,
                hiddenElementIdsJson: hiddenElementIdsJson,
                addedElementsJson: addedElementsJson,
                elementOrderOverrideJson: elementOrderOverrideJson,
                version: version,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<
                    i1.$ProductVariantsTableTable,
                    i1.ProductVariantsTableData
                  >(table),
                  i1.$$ProductVariantsTableTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({baseTemplateId = false, defaultPrinterIdOverride = false}) {
                return i0.PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [],
                  addJoins:
                      <
                        T extends i0.TableManagerState<
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic
                        >
                      >(state) {
                        if (baseTemplateId) {
                          state =
                              state.withJoin(
                                    currentTable: table,
                                    currentColumn: table.baseTemplateId,
                                    referencedTable: i1
                                        .$$ProductVariantsTableTableReferences
                                        ._baseTemplateIdTable(db),
                                    referencedColumn: i1
                                        .$$ProductVariantsTableTableReferences
                                        ._baseTemplateIdTable(db)
                                        .id,
                                  )
                                  as T;
                        }
                        if (defaultPrinterIdOverride) {
                          state =
                              state.withJoin(
                                    currentTable: table,
                                    currentColumn:
                                        table.defaultPrinterIdOverride,
                                    referencedTable: i1
                                        .$$ProductVariantsTableTableReferences
                                        ._defaultPrinterIdOverrideTable(db),
                                    referencedColumn: i1
                                        .$$ProductVariantsTableTableReferences
                                        ._defaultPrinterIdOverrideTable(db)
                                        .id,
                                  )
                                  as T;
                        }

                        return state;
                      },
                  getPrefetchedDataCallback: (items) async {
                    return [];
                  },
                );
              },
        ),
      );
}

typedef $$ProductVariantsTableTableProcessedTableManager =
    i0.ProcessedTableManager<
      i0.GeneratedDatabase,
      i1.$ProductVariantsTableTable,
      i1.ProductVariantsTableData,
      i1.$$ProductVariantsTableTableFilterComposer,
      i1.$$ProductVariantsTableTableOrderingComposer,
      i1.$$ProductVariantsTableTableAnnotationComposer,
      $$ProductVariantsTableTableCreateCompanionBuilder,
      $$ProductVariantsTableTableUpdateCompanionBuilder,
      (i1.ProductVariantsTableData, i1.$$ProductVariantsTableTableReferences),
      i1.ProductVariantsTableData,
      i0.PrefetchHooks Function({
        bool baseTemplateId,
        bool defaultPrinterIdOverride,
      })
    >;
typedef $$PrintJobsTableTableCreateCompanionBuilder =
    i1.PrintJobsTableCompanion Function({
      required String id,
      required String baseTemplateId,
      i0.Value<String?> variantId,
      required String printerId,
      required String printerNameSnapshot,
      required String protocolUsed,
      i0.Value<int> copies,
      required String status,
      i0.Value<String?> errorMessage,
      i0.Value<String> resolvedDataSnapshotJson,
      i0.Value<String?> counterRangeUsed,
      required DateTime createdAt,
      i0.Value<DateTime?> completedAt,
      i0.Value<int> rowid,
    });
typedef $$PrintJobsTableTableUpdateCompanionBuilder =
    i1.PrintJobsTableCompanion Function({
      i0.Value<String> id,
      i0.Value<String> baseTemplateId,
      i0.Value<String?> variantId,
      i0.Value<String> printerId,
      i0.Value<String> printerNameSnapshot,
      i0.Value<String> protocolUsed,
      i0.Value<int> copies,
      i0.Value<String> status,
      i0.Value<String?> errorMessage,
      i0.Value<String> resolvedDataSnapshotJson,
      i0.Value<String?> counterRangeUsed,
      i0.Value<DateTime> createdAt,
      i0.Value<DateTime?> completedAt,
      i0.Value<int> rowid,
    });

class $$PrintJobsTableTableFilterComposer
    extends i0.Composer<i0.GeneratedDatabase, i1.$PrintJobsTableTable> {
  $$PrintJobsTableTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  i0.ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => i0.ColumnFilters(column),
  );

  i0.ColumnFilters<String> get baseTemplateId => $composableBuilder(
    column: $table.baseTemplateId,
    builder: (column) => i0.ColumnFilters(column),
  );

  i0.ColumnFilters<String> get variantId => $composableBuilder(
    column: $table.variantId,
    builder: (column) => i0.ColumnFilters(column),
  );

  i0.ColumnFilters<String> get printerId => $composableBuilder(
    column: $table.printerId,
    builder: (column) => i0.ColumnFilters(column),
  );

  i0.ColumnFilters<String> get printerNameSnapshot => $composableBuilder(
    column: $table.printerNameSnapshot,
    builder: (column) => i0.ColumnFilters(column),
  );

  i0.ColumnFilters<String> get protocolUsed => $composableBuilder(
    column: $table.protocolUsed,
    builder: (column) => i0.ColumnFilters(column),
  );

  i0.ColumnFilters<int> get copies => $composableBuilder(
    column: $table.copies,
    builder: (column) => i0.ColumnFilters(column),
  );

  i0.ColumnFilters<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => i0.ColumnFilters(column),
  );

  i0.ColumnFilters<String> get errorMessage => $composableBuilder(
    column: $table.errorMessage,
    builder: (column) => i0.ColumnFilters(column),
  );

  i0.ColumnFilters<String> get resolvedDataSnapshotJson => $composableBuilder(
    column: $table.resolvedDataSnapshotJson,
    builder: (column) => i0.ColumnFilters(column),
  );

  i0.ColumnFilters<String> get counterRangeUsed => $composableBuilder(
    column: $table.counterRangeUsed,
    builder: (column) => i0.ColumnFilters(column),
  );

  i0.ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => i0.ColumnFilters(column),
  );

  i0.ColumnFilters<DateTime> get completedAt => $composableBuilder(
    column: $table.completedAt,
    builder: (column) => i0.ColumnFilters(column),
  );
}

class $$PrintJobsTableTableOrderingComposer
    extends i0.Composer<i0.GeneratedDatabase, i1.$PrintJobsTableTable> {
  $$PrintJobsTableTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  i0.ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => i0.ColumnOrderings(column),
  );

  i0.ColumnOrderings<String> get baseTemplateId => $composableBuilder(
    column: $table.baseTemplateId,
    builder: (column) => i0.ColumnOrderings(column),
  );

  i0.ColumnOrderings<String> get variantId => $composableBuilder(
    column: $table.variantId,
    builder: (column) => i0.ColumnOrderings(column),
  );

  i0.ColumnOrderings<String> get printerId => $composableBuilder(
    column: $table.printerId,
    builder: (column) => i0.ColumnOrderings(column),
  );

  i0.ColumnOrderings<String> get printerNameSnapshot => $composableBuilder(
    column: $table.printerNameSnapshot,
    builder: (column) => i0.ColumnOrderings(column),
  );

  i0.ColumnOrderings<String> get protocolUsed => $composableBuilder(
    column: $table.protocolUsed,
    builder: (column) => i0.ColumnOrderings(column),
  );

  i0.ColumnOrderings<int> get copies => $composableBuilder(
    column: $table.copies,
    builder: (column) => i0.ColumnOrderings(column),
  );

  i0.ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => i0.ColumnOrderings(column),
  );

  i0.ColumnOrderings<String> get errorMessage => $composableBuilder(
    column: $table.errorMessage,
    builder: (column) => i0.ColumnOrderings(column),
  );

  i0.ColumnOrderings<String> get resolvedDataSnapshotJson => $composableBuilder(
    column: $table.resolvedDataSnapshotJson,
    builder: (column) => i0.ColumnOrderings(column),
  );

  i0.ColumnOrderings<String> get counterRangeUsed => $composableBuilder(
    column: $table.counterRangeUsed,
    builder: (column) => i0.ColumnOrderings(column),
  );

  i0.ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => i0.ColumnOrderings(column),
  );

  i0.ColumnOrderings<DateTime> get completedAt => $composableBuilder(
    column: $table.completedAt,
    builder: (column) => i0.ColumnOrderings(column),
  );
}

class $$PrintJobsTableTableAnnotationComposer
    extends i0.Composer<i0.GeneratedDatabase, i1.$PrintJobsTableTable> {
  $$PrintJobsTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  i0.GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  i0.GeneratedColumn<String> get baseTemplateId => $composableBuilder(
    column: $table.baseTemplateId,
    builder: (column) => column,
  );

  i0.GeneratedColumn<String> get variantId =>
      $composableBuilder(column: $table.variantId, builder: (column) => column);

  i0.GeneratedColumn<String> get printerId =>
      $composableBuilder(column: $table.printerId, builder: (column) => column);

  i0.GeneratedColumn<String> get printerNameSnapshot => $composableBuilder(
    column: $table.printerNameSnapshot,
    builder: (column) => column,
  );

  i0.GeneratedColumn<String> get protocolUsed => $composableBuilder(
    column: $table.protocolUsed,
    builder: (column) => column,
  );

  i0.GeneratedColumn<int> get copies =>
      $composableBuilder(column: $table.copies, builder: (column) => column);

  i0.GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  i0.GeneratedColumn<String> get errorMessage => $composableBuilder(
    column: $table.errorMessage,
    builder: (column) => column,
  );

  i0.GeneratedColumn<String> get resolvedDataSnapshotJson => $composableBuilder(
    column: $table.resolvedDataSnapshotJson,
    builder: (column) => column,
  );

  i0.GeneratedColumn<String> get counterRangeUsed => $composableBuilder(
    column: $table.counterRangeUsed,
    builder: (column) => column,
  );

  i0.GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  i0.GeneratedColumn<DateTime> get completedAt => $composableBuilder(
    column: $table.completedAt,
    builder: (column) => column,
  );
}

class $$PrintJobsTableTableTableManager
    extends
        i0.RootTableManager<
          i0.GeneratedDatabase,
          i1.$PrintJobsTableTable,
          i1.PrintJobsTableData,
          i1.$$PrintJobsTableTableFilterComposer,
          i1.$$PrintJobsTableTableOrderingComposer,
          i1.$$PrintJobsTableTableAnnotationComposer,
          $$PrintJobsTableTableCreateCompanionBuilder,
          $$PrintJobsTableTableUpdateCompanionBuilder,
          (
            i1.PrintJobsTableData,
            i0.BaseReferences<
              i0.GeneratedDatabase,
              i1.$PrintJobsTableTable,
              i1.PrintJobsTableData
            >,
          ),
          i1.PrintJobsTableData,
          i0.PrefetchHooks Function()
        > {
  $$PrintJobsTableTableTableManager(
    i0.GeneratedDatabase db,
    i1.$PrintJobsTableTable table,
  ) : super(
        i0.TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              i1.$$PrintJobsTableTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              i1.$$PrintJobsTableTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => i1
              .$$PrintJobsTableTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                i0.Value<String> id = const i0.Value.absent(),
                i0.Value<String> baseTemplateId = const i0.Value.absent(),
                i0.Value<String?> variantId = const i0.Value.absent(),
                i0.Value<String> printerId = const i0.Value.absent(),
                i0.Value<String> printerNameSnapshot = const i0.Value.absent(),
                i0.Value<String> protocolUsed = const i0.Value.absent(),
                i0.Value<int> copies = const i0.Value.absent(),
                i0.Value<String> status = const i0.Value.absent(),
                i0.Value<String?> errorMessage = const i0.Value.absent(),
                i0.Value<String> resolvedDataSnapshotJson =
                    const i0.Value.absent(),
                i0.Value<String?> counterRangeUsed = const i0.Value.absent(),
                i0.Value<DateTime> createdAt = const i0.Value.absent(),
                i0.Value<DateTime?> completedAt = const i0.Value.absent(),
                i0.Value<int> rowid = const i0.Value.absent(),
              }) => i1.PrintJobsTableCompanion(
                id: id,
                baseTemplateId: baseTemplateId,
                variantId: variantId,
                printerId: printerId,
                printerNameSnapshot: printerNameSnapshot,
                protocolUsed: protocolUsed,
                copies: copies,
                status: status,
                errorMessage: errorMessage,
                resolvedDataSnapshotJson: resolvedDataSnapshotJson,
                counterRangeUsed: counterRangeUsed,
                createdAt: createdAt,
                completedAt: completedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String baseTemplateId,
                i0.Value<String?> variantId = const i0.Value.absent(),
                required String printerId,
                required String printerNameSnapshot,
                required String protocolUsed,
                i0.Value<int> copies = const i0.Value.absent(),
                required String status,
                i0.Value<String?> errorMessage = const i0.Value.absent(),
                i0.Value<String> resolvedDataSnapshotJson =
                    const i0.Value.absent(),
                i0.Value<String?> counterRangeUsed = const i0.Value.absent(),
                required DateTime createdAt,
                i0.Value<DateTime?> completedAt = const i0.Value.absent(),
                i0.Value<int> rowid = const i0.Value.absent(),
              }) => i1.PrintJobsTableCompanion.insert(
                id: id,
                baseTemplateId: baseTemplateId,
                variantId: variantId,
                printerId: printerId,
                printerNameSnapshot: printerNameSnapshot,
                protocolUsed: protocolUsed,
                copies: copies,
                status: status,
                errorMessage: errorMessage,
                resolvedDataSnapshotJson: resolvedDataSnapshotJson,
                counterRangeUsed: counterRangeUsed,
                createdAt: createdAt,
                completedAt: completedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<i1.$PrintJobsTableTable, i1.PrintJobsTableData>(
                    table,
                  ),
                  i0.BaseReferences<
                    i0.GeneratedDatabase,
                    i1.$PrintJobsTableTable,
                    i1.PrintJobsTableData
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$PrintJobsTableTableProcessedTableManager =
    i0.ProcessedTableManager<
      i0.GeneratedDatabase,
      i1.$PrintJobsTableTable,
      i1.PrintJobsTableData,
      i1.$$PrintJobsTableTableFilterComposer,
      i1.$$PrintJobsTableTableOrderingComposer,
      i1.$$PrintJobsTableTableAnnotationComposer,
      $$PrintJobsTableTableCreateCompanionBuilder,
      $$PrintJobsTableTableUpdateCompanionBuilder,
      (
        i1.PrintJobsTableData,
        i0.BaseReferences<
          i0.GeneratedDatabase,
          i1.$PrintJobsTableTable,
          i1.PrintJobsTableData
        >,
      ),
      i1.PrintJobsTableData,
      i0.PrefetchHooks Function()
    >;
typedef $$SerialCountersTableTableCreateCompanionBuilder =
    i1.SerialCountersTableCompanion Function({
      required String id,
      required String key,
      required String scope,
      i0.Value<String?> scopeRefId,
      i0.Value<int> currentValue,
      i0.Value<int> step,
      i0.Value<int> padWidth,
      i0.Value<String> prefix,
      i0.Value<String> suffix,
      required DateTime updatedAt,
      i0.Value<int> rowid,
    });
typedef $$SerialCountersTableTableUpdateCompanionBuilder =
    i1.SerialCountersTableCompanion Function({
      i0.Value<String> id,
      i0.Value<String> key,
      i0.Value<String> scope,
      i0.Value<String?> scopeRefId,
      i0.Value<int> currentValue,
      i0.Value<int> step,
      i0.Value<int> padWidth,
      i0.Value<String> prefix,
      i0.Value<String> suffix,
      i0.Value<DateTime> updatedAt,
      i0.Value<int> rowid,
    });

class $$SerialCountersTableTableFilterComposer
    extends i0.Composer<i0.GeneratedDatabase, i1.$SerialCountersTableTable> {
  $$SerialCountersTableTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  i0.ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => i0.ColumnFilters(column),
  );

  i0.ColumnFilters<String> get key => $composableBuilder(
    column: $table.key,
    builder: (column) => i0.ColumnFilters(column),
  );

  i0.ColumnFilters<String> get scope => $composableBuilder(
    column: $table.scope,
    builder: (column) => i0.ColumnFilters(column),
  );

  i0.ColumnFilters<String> get scopeRefId => $composableBuilder(
    column: $table.scopeRefId,
    builder: (column) => i0.ColumnFilters(column),
  );

  i0.ColumnFilters<int> get currentValue => $composableBuilder(
    column: $table.currentValue,
    builder: (column) => i0.ColumnFilters(column),
  );

  i0.ColumnFilters<int> get step => $composableBuilder(
    column: $table.step,
    builder: (column) => i0.ColumnFilters(column),
  );

  i0.ColumnFilters<int> get padWidth => $composableBuilder(
    column: $table.padWidth,
    builder: (column) => i0.ColumnFilters(column),
  );

  i0.ColumnFilters<String> get prefix => $composableBuilder(
    column: $table.prefix,
    builder: (column) => i0.ColumnFilters(column),
  );

  i0.ColumnFilters<String> get suffix => $composableBuilder(
    column: $table.suffix,
    builder: (column) => i0.ColumnFilters(column),
  );

  i0.ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => i0.ColumnFilters(column),
  );
}

class $$SerialCountersTableTableOrderingComposer
    extends i0.Composer<i0.GeneratedDatabase, i1.$SerialCountersTableTable> {
  $$SerialCountersTableTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  i0.ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => i0.ColumnOrderings(column),
  );

  i0.ColumnOrderings<String> get key => $composableBuilder(
    column: $table.key,
    builder: (column) => i0.ColumnOrderings(column),
  );

  i0.ColumnOrderings<String> get scope => $composableBuilder(
    column: $table.scope,
    builder: (column) => i0.ColumnOrderings(column),
  );

  i0.ColumnOrderings<String> get scopeRefId => $composableBuilder(
    column: $table.scopeRefId,
    builder: (column) => i0.ColumnOrderings(column),
  );

  i0.ColumnOrderings<int> get currentValue => $composableBuilder(
    column: $table.currentValue,
    builder: (column) => i0.ColumnOrderings(column),
  );

  i0.ColumnOrderings<int> get step => $composableBuilder(
    column: $table.step,
    builder: (column) => i0.ColumnOrderings(column),
  );

  i0.ColumnOrderings<int> get padWidth => $composableBuilder(
    column: $table.padWidth,
    builder: (column) => i0.ColumnOrderings(column),
  );

  i0.ColumnOrderings<String> get prefix => $composableBuilder(
    column: $table.prefix,
    builder: (column) => i0.ColumnOrderings(column),
  );

  i0.ColumnOrderings<String> get suffix => $composableBuilder(
    column: $table.suffix,
    builder: (column) => i0.ColumnOrderings(column),
  );

  i0.ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => i0.ColumnOrderings(column),
  );
}

class $$SerialCountersTableTableAnnotationComposer
    extends i0.Composer<i0.GeneratedDatabase, i1.$SerialCountersTableTable> {
  $$SerialCountersTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  i0.GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  i0.GeneratedColumn<String> get key =>
      $composableBuilder(column: $table.key, builder: (column) => column);

  i0.GeneratedColumn<String> get scope =>
      $composableBuilder(column: $table.scope, builder: (column) => column);

  i0.GeneratedColumn<String> get scopeRefId => $composableBuilder(
    column: $table.scopeRefId,
    builder: (column) => column,
  );

  i0.GeneratedColumn<int> get currentValue => $composableBuilder(
    column: $table.currentValue,
    builder: (column) => column,
  );

  i0.GeneratedColumn<int> get step =>
      $composableBuilder(column: $table.step, builder: (column) => column);

  i0.GeneratedColumn<int> get padWidth =>
      $composableBuilder(column: $table.padWidth, builder: (column) => column);

  i0.GeneratedColumn<String> get prefix =>
      $composableBuilder(column: $table.prefix, builder: (column) => column);

  i0.GeneratedColumn<String> get suffix =>
      $composableBuilder(column: $table.suffix, builder: (column) => column);

  i0.GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$SerialCountersTableTableTableManager
    extends
        i0.RootTableManager<
          i0.GeneratedDatabase,
          i1.$SerialCountersTableTable,
          i1.SerialCountersTableData,
          i1.$$SerialCountersTableTableFilterComposer,
          i1.$$SerialCountersTableTableOrderingComposer,
          i1.$$SerialCountersTableTableAnnotationComposer,
          $$SerialCountersTableTableCreateCompanionBuilder,
          $$SerialCountersTableTableUpdateCompanionBuilder,
          (
            i1.SerialCountersTableData,
            i0.BaseReferences<
              i0.GeneratedDatabase,
              i1.$SerialCountersTableTable,
              i1.SerialCountersTableData
            >,
          ),
          i1.SerialCountersTableData,
          i0.PrefetchHooks Function()
        > {
  $$SerialCountersTableTableTableManager(
    i0.GeneratedDatabase db,
    i1.$SerialCountersTableTable table,
  ) : super(
        i0.TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => i1
              .$$SerialCountersTableTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              i1.$$SerialCountersTableTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              i1.$$SerialCountersTableTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                i0.Value<String> id = const i0.Value.absent(),
                i0.Value<String> key = const i0.Value.absent(),
                i0.Value<String> scope = const i0.Value.absent(),
                i0.Value<String?> scopeRefId = const i0.Value.absent(),
                i0.Value<int> currentValue = const i0.Value.absent(),
                i0.Value<int> step = const i0.Value.absent(),
                i0.Value<int> padWidth = const i0.Value.absent(),
                i0.Value<String> prefix = const i0.Value.absent(),
                i0.Value<String> suffix = const i0.Value.absent(),
                i0.Value<DateTime> updatedAt = const i0.Value.absent(),
                i0.Value<int> rowid = const i0.Value.absent(),
              }) => i1.SerialCountersTableCompanion(
                id: id,
                key: key,
                scope: scope,
                scopeRefId: scopeRefId,
                currentValue: currentValue,
                step: step,
                padWidth: padWidth,
                prefix: prefix,
                suffix: suffix,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String key,
                required String scope,
                i0.Value<String?> scopeRefId = const i0.Value.absent(),
                i0.Value<int> currentValue = const i0.Value.absent(),
                i0.Value<int> step = const i0.Value.absent(),
                i0.Value<int> padWidth = const i0.Value.absent(),
                i0.Value<String> prefix = const i0.Value.absent(),
                i0.Value<String> suffix = const i0.Value.absent(),
                required DateTime updatedAt,
                i0.Value<int> rowid = const i0.Value.absent(),
              }) => i1.SerialCountersTableCompanion.insert(
                id: id,
                key: key,
                scope: scope,
                scopeRefId: scopeRefId,
                currentValue: currentValue,
                step: step,
                padWidth: padWidth,
                prefix: prefix,
                suffix: suffix,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<
                    i1.$SerialCountersTableTable,
                    i1.SerialCountersTableData
                  >(table),
                  i0.BaseReferences<
                    i0.GeneratedDatabase,
                    i1.$SerialCountersTableTable,
                    i1.SerialCountersTableData
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$SerialCountersTableTableProcessedTableManager =
    i0.ProcessedTableManager<
      i0.GeneratedDatabase,
      i1.$SerialCountersTableTable,
      i1.SerialCountersTableData,
      i1.$$SerialCountersTableTableFilterComposer,
      i1.$$SerialCountersTableTableOrderingComposer,
      i1.$$SerialCountersTableTableAnnotationComposer,
      $$SerialCountersTableTableCreateCompanionBuilder,
      $$SerialCountersTableTableUpdateCompanionBuilder,
      (
        i1.SerialCountersTableData,
        i0.BaseReferences<
          i0.GeneratedDatabase,
          i1.$SerialCountersTableTable,
          i1.SerialCountersTableData
        >,
      ),
      i1.SerialCountersTableData,
      i0.PrefetchHooks Function()
    >;

class $PrintersTableTable extends i2.PrintersTable
    with i0.TableInfo<$PrintersTableTable, i1.PrintersTableData> {
  @override
  final i0.GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PrintersTableTable(this.attachedDatabase, [this._alias]);
  static const i0.VerificationMeta _idMeta = const i0.VerificationMeta('id');
  @override
  late final i0.GeneratedColumn<String> id = i0.GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: i0.DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const i0.VerificationMeta _nameMeta = const i0.VerificationMeta(
    'name',
  );
  @override
  late final i0.GeneratedColumn<String> name = i0.GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: i0.DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const i0.VerificationMeta _modelMeta = const i0.VerificationMeta(
    'model',
  );
  @override
  late final i0.GeneratedColumn<String> model = i0.GeneratedColumn<String>(
    'model',
    aliasedName,
    false,
    type: i0.DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const i3.Constant(''),
  );
  static const i0.VerificationMeta _protocolIdMeta = const i0.VerificationMeta(
    'protocolId',
  );
  @override
  late final i0.GeneratedColumn<String> protocolId = i0.GeneratedColumn<String>(
    'protocol_id',
    aliasedName,
    false,
    type: i0.DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const i0.VerificationMeta _transportTypeMeta =
      const i0.VerificationMeta('transportType');
  @override
  late final i0.GeneratedColumn<String> transportType =
      i0.GeneratedColumn<String>(
        'transport_type',
        aliasedName,
        false,
        type: i0.DriftSqlType.string,
        requiredDuringInsert: false,
        defaultValue: const i3.Constant('tcp9100'),
      );
  static const i0.VerificationMeta _hostMeta = const i0.VerificationMeta(
    'host',
  );
  @override
  late final i0.GeneratedColumn<String> host = i0.GeneratedColumn<String>(
    'host',
    aliasedName,
    false,
    type: i0.DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const i3.Constant(''),
  );
  static const i0.VerificationMeta _portMeta = const i0.VerificationMeta(
    'port',
  );
  @override
  late final i0.GeneratedColumn<int> port = i0.GeneratedColumn<int>(
    'port',
    aliasedName,
    false,
    type: i0.DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const i3.Constant(9100),
  );
  static const i0.VerificationMeta _dpiMeta = const i0.VerificationMeta('dpi');
  @override
  late final i0.GeneratedColumn<int> dpi = i0.GeneratedColumn<int>(
    'dpi',
    aliasedName,
    false,
    type: i0.DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const i3.Constant(203),
  );
  static const i0.VerificationMeta _maxWidthUmMeta = const i0.VerificationMeta(
    'maxWidthUm',
  );
  @override
  late final i0.GeneratedColumn<int> maxWidthUm = i0.GeneratedColumn<int>(
    'max_width_um',
    aliasedName,
    false,
    type: i0.DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const i3.Constant(104000),
  );
  static const i0.VerificationMeta _textRenderModeMeta =
      const i0.VerificationMeta('textRenderMode');
  @override
  late final i0.GeneratedColumn<String> textRenderMode =
      i0.GeneratedColumn<String>(
        'text_render_mode',
        aliasedName,
        false,
        type: i0.DriftSqlType.string,
        requiredDuringInsert: false,
        defaultValue: const i3.Constant('smartHybrid'),
      );
  static const i0.VerificationMeta _residentUnicodeFontNameMeta =
      const i0.VerificationMeta('residentUnicodeFontName');
  @override
  late final i0.GeneratedColumn<String> residentUnicodeFontName =
      i0.GeneratedColumn<String>(
        'resident_unicode_font_name',
        aliasedName,
        true,
        type: i0.DriftSqlType.string,
        requiredDuringInsert: false,
      );
  static const i0.VerificationMeta _isActiveMeta = const i0.VerificationMeta(
    'isActive',
  );
  @override
  late final i0.GeneratedColumn<bool> isActive = i0.GeneratedColumn<bool>(
    'is_active',
    aliasedName,
    false,
    type: i0.DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: i0.GeneratedColumn.constraintsDependsOnDialect({
      i0.SqlDialect.sqlite: 'CHECK ("is_active" IN (0, 1))',
      i0.SqlDialect.postgres: '',
    }),
    defaultValue: const i3.Constant(true),
  );
  static const i0.VerificationMeta _updatedAtMeta = const i0.VerificationMeta(
    'updatedAt',
  );
  @override
  late final i0.GeneratedColumn<DateTime> updatedAt =
      i0.GeneratedColumn<DateTime>(
        'updated_at',
        aliasedName,
        false,
        type: i0.DriftSqlType.dateTime,
        requiredDuringInsert: true,
      );
  @override
  List<i0.GeneratedColumn> get $columns => [
    id,
    name,
    model,
    protocolId,
    transportType,
    host,
    port,
    dpi,
    maxWidthUm,
    textRenderMode,
    residentUnicodeFontName,
    isActive,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'printers';
  @override
  i0.VerificationContext validateIntegrity(
    i0.Insertable<i1.PrintersTableData> instance, {
    bool isInserting = false,
  }) {
    final context = i0.VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('model')) {
      context.handle(
        _modelMeta,
        model.isAcceptableOrUnknown(data['model']!, _modelMeta),
      );
    }
    if (data.containsKey('protocol_id')) {
      context.handle(
        _protocolIdMeta,
        protocolId.isAcceptableOrUnknown(data['protocol_id']!, _protocolIdMeta),
      );
    } else if (isInserting) {
      context.missing(_protocolIdMeta);
    }
    if (data.containsKey('transport_type')) {
      context.handle(
        _transportTypeMeta,
        transportType.isAcceptableOrUnknown(
          data['transport_type']!,
          _transportTypeMeta,
        ),
      );
    }
    if (data.containsKey('host')) {
      context.handle(
        _hostMeta,
        host.isAcceptableOrUnknown(data['host']!, _hostMeta),
      );
    }
    if (data.containsKey('port')) {
      context.handle(
        _portMeta,
        port.isAcceptableOrUnknown(data['port']!, _portMeta),
      );
    }
    if (data.containsKey('dpi')) {
      context.handle(
        _dpiMeta,
        dpi.isAcceptableOrUnknown(data['dpi']!, _dpiMeta),
      );
    }
    if (data.containsKey('max_width_um')) {
      context.handle(
        _maxWidthUmMeta,
        maxWidthUm.isAcceptableOrUnknown(
          data['max_width_um']!,
          _maxWidthUmMeta,
        ),
      );
    }
    if (data.containsKey('text_render_mode')) {
      context.handle(
        _textRenderModeMeta,
        textRenderMode.isAcceptableOrUnknown(
          data['text_render_mode']!,
          _textRenderModeMeta,
        ),
      );
    }
    if (data.containsKey('resident_unicode_font_name')) {
      context.handle(
        _residentUnicodeFontNameMeta,
        residentUnicodeFontName.isAcceptableOrUnknown(
          data['resident_unicode_font_name']!,
          _residentUnicodeFontNameMeta,
        ),
      );
    }
    if (data.containsKey('is_active')) {
      context.handle(
        _isActiveMeta,
        isActive.isAcceptableOrUnknown(data['is_active']!, _isActiveMeta),
      );
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    return context;
  }

  @override
  Set<i0.GeneratedColumn> get $primaryKey => {id};
  @override
  i1.PrintersTableData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return i1.PrintersTableData(
      id: attachedDatabase.typeMapping.read(
        i0.DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        i0.DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      model: attachedDatabase.typeMapping.read(
        i0.DriftSqlType.string,
        data['${effectivePrefix}model'],
      )!,
      protocolId: attachedDatabase.typeMapping.read(
        i0.DriftSqlType.string,
        data['${effectivePrefix}protocol_id'],
      )!,
      transportType: attachedDatabase.typeMapping.read(
        i0.DriftSqlType.string,
        data['${effectivePrefix}transport_type'],
      )!,
      host: attachedDatabase.typeMapping.read(
        i0.DriftSqlType.string,
        data['${effectivePrefix}host'],
      )!,
      port: attachedDatabase.typeMapping.read(
        i0.DriftSqlType.int,
        data['${effectivePrefix}port'],
      )!,
      dpi: attachedDatabase.typeMapping.read(
        i0.DriftSqlType.int,
        data['${effectivePrefix}dpi'],
      )!,
      maxWidthUm: attachedDatabase.typeMapping.read(
        i0.DriftSqlType.int,
        data['${effectivePrefix}max_width_um'],
      )!,
      textRenderMode: attachedDatabase.typeMapping.read(
        i0.DriftSqlType.string,
        data['${effectivePrefix}text_render_mode'],
      )!,
      residentUnicodeFontName: attachedDatabase.typeMapping.read(
        i0.DriftSqlType.string,
        data['${effectivePrefix}resident_unicode_font_name'],
      ),
      isActive: attachedDatabase.typeMapping.read(
        i0.DriftSqlType.bool,
        data['${effectivePrefix}is_active'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        i0.DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $PrintersTableTable createAlias(String alias) {
    return $PrintersTableTable(attachedDatabase, alias);
  }
}

class PrintersTableData extends i0.DataClass
    implements i0.Insertable<i1.PrintersTableData> {
  final String id;
  final String name;
  final String model;
  final String protocolId;
  final String transportType;
  final String host;
  final int port;
  final int dpi;
  final int maxWidthUm;
  final String textRenderMode;
  final String? residentUnicodeFontName;
  final bool isActive;
  final DateTime updatedAt;
  const PrintersTableData({
    required this.id,
    required this.name,
    required this.model,
    required this.protocolId,
    required this.transportType,
    required this.host,
    required this.port,
    required this.dpi,
    required this.maxWidthUm,
    required this.textRenderMode,
    this.residentUnicodeFontName,
    required this.isActive,
    required this.updatedAt,
  });
  @override
  Map<String, i0.Expression> toColumns(bool nullToAbsent) {
    final map = <String, i0.Expression>{};
    map['id'] = i0.Variable<String>(id);
    map['name'] = i0.Variable<String>(name);
    map['model'] = i0.Variable<String>(model);
    map['protocol_id'] = i0.Variable<String>(protocolId);
    map['transport_type'] = i0.Variable<String>(transportType);
    map['host'] = i0.Variable<String>(host);
    map['port'] = i0.Variable<int>(port);
    map['dpi'] = i0.Variable<int>(dpi);
    map['max_width_um'] = i0.Variable<int>(maxWidthUm);
    map['text_render_mode'] = i0.Variable<String>(textRenderMode);
    if (!nullToAbsent || residentUnicodeFontName != null) {
      map['resident_unicode_font_name'] = i0.Variable<String>(
        residentUnicodeFontName,
      );
    }
    map['is_active'] = i0.Variable<bool>(isActive);
    map['updated_at'] = i0.Variable<DateTime>(updatedAt);
    return map;
  }

  i1.PrintersTableCompanion toCompanion(bool nullToAbsent) {
    return i1.PrintersTableCompanion(
      id: i0.Value(id),
      name: i0.Value(name),
      model: i0.Value(model),
      protocolId: i0.Value(protocolId),
      transportType: i0.Value(transportType),
      host: i0.Value(host),
      port: i0.Value(port),
      dpi: i0.Value(dpi),
      maxWidthUm: i0.Value(maxWidthUm),
      textRenderMode: i0.Value(textRenderMode),
      residentUnicodeFontName: residentUnicodeFontName == null && nullToAbsent
          ? const i0.Value.absent()
          : i0.Value(residentUnicodeFontName),
      isActive: i0.Value(isActive),
      updatedAt: i0.Value(updatedAt),
    );
  }

  factory PrintersTableData.fromJson(
    Map<String, dynamic> json, {
    i0.ValueSerializer? serializer,
  }) {
    serializer ??= i0.driftRuntimeOptions.defaultSerializer;
    return PrintersTableData(
      id: serializer.fromJson<String>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      model: serializer.fromJson<String>(json['model']),
      protocolId: serializer.fromJson<String>(json['protocolId']),
      transportType: serializer.fromJson<String>(json['transportType']),
      host: serializer.fromJson<String>(json['host']),
      port: serializer.fromJson<int>(json['port']),
      dpi: serializer.fromJson<int>(json['dpi']),
      maxWidthUm: serializer.fromJson<int>(json['maxWidthUm']),
      textRenderMode: serializer.fromJson<String>(json['textRenderMode']),
      residentUnicodeFontName: serializer.fromJson<String?>(
        json['residentUnicodeFontName'],
      ),
      isActive: serializer.fromJson<bool>(json['isActive']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({i0.ValueSerializer? serializer}) {
    serializer ??= i0.driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'name': serializer.toJson<String>(name),
      'model': serializer.toJson<String>(model),
      'protocolId': serializer.toJson<String>(protocolId),
      'transportType': serializer.toJson<String>(transportType),
      'host': serializer.toJson<String>(host),
      'port': serializer.toJson<int>(port),
      'dpi': serializer.toJson<int>(dpi),
      'maxWidthUm': serializer.toJson<int>(maxWidthUm),
      'textRenderMode': serializer.toJson<String>(textRenderMode),
      'residentUnicodeFontName': serializer.toJson<String?>(
        residentUnicodeFontName,
      ),
      'isActive': serializer.toJson<bool>(isActive),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  i1.PrintersTableData copyWith({
    String? id,
    String? name,
    String? model,
    String? protocolId,
    String? transportType,
    String? host,
    int? port,
    int? dpi,
    int? maxWidthUm,
    String? textRenderMode,
    i0.Value<String?> residentUnicodeFontName = const i0.Value.absent(),
    bool? isActive,
    DateTime? updatedAt,
  }) => i1.PrintersTableData(
    id: id ?? this.id,
    name: name ?? this.name,
    model: model ?? this.model,
    protocolId: protocolId ?? this.protocolId,
    transportType: transportType ?? this.transportType,
    host: host ?? this.host,
    port: port ?? this.port,
    dpi: dpi ?? this.dpi,
    maxWidthUm: maxWidthUm ?? this.maxWidthUm,
    textRenderMode: textRenderMode ?? this.textRenderMode,
    residentUnicodeFontName: residentUnicodeFontName.present
        ? residentUnicodeFontName.value
        : this.residentUnicodeFontName,
    isActive: isActive ?? this.isActive,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  PrintersTableData copyWithCompanion(i1.PrintersTableCompanion data) {
    return PrintersTableData(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      model: data.model.present ? data.model.value : this.model,
      protocolId: data.protocolId.present
          ? data.protocolId.value
          : this.protocolId,
      transportType: data.transportType.present
          ? data.transportType.value
          : this.transportType,
      host: data.host.present ? data.host.value : this.host,
      port: data.port.present ? data.port.value : this.port,
      dpi: data.dpi.present ? data.dpi.value : this.dpi,
      maxWidthUm: data.maxWidthUm.present
          ? data.maxWidthUm.value
          : this.maxWidthUm,
      textRenderMode: data.textRenderMode.present
          ? data.textRenderMode.value
          : this.textRenderMode,
      residentUnicodeFontName: data.residentUnicodeFontName.present
          ? data.residentUnicodeFontName.value
          : this.residentUnicodeFontName,
      isActive: data.isActive.present ? data.isActive.value : this.isActive,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('PrintersTableData(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('model: $model, ')
          ..write('protocolId: $protocolId, ')
          ..write('transportType: $transportType, ')
          ..write('host: $host, ')
          ..write('port: $port, ')
          ..write('dpi: $dpi, ')
          ..write('maxWidthUm: $maxWidthUm, ')
          ..write('textRenderMode: $textRenderMode, ')
          ..write('residentUnicodeFontName: $residentUnicodeFontName, ')
          ..write('isActive: $isActive, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    name,
    model,
    protocolId,
    transportType,
    host,
    port,
    dpi,
    maxWidthUm,
    textRenderMode,
    residentUnicodeFontName,
    isActive,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is i1.PrintersTableData &&
          other.id == this.id &&
          other.name == this.name &&
          other.model == this.model &&
          other.protocolId == this.protocolId &&
          other.transportType == this.transportType &&
          other.host == this.host &&
          other.port == this.port &&
          other.dpi == this.dpi &&
          other.maxWidthUm == this.maxWidthUm &&
          other.textRenderMode == this.textRenderMode &&
          other.residentUnicodeFontName == this.residentUnicodeFontName &&
          other.isActive == this.isActive &&
          other.updatedAt == this.updatedAt);
}

class PrintersTableCompanion extends i0.UpdateCompanion<i1.PrintersTableData> {
  final i0.Value<String> id;
  final i0.Value<String> name;
  final i0.Value<String> model;
  final i0.Value<String> protocolId;
  final i0.Value<String> transportType;
  final i0.Value<String> host;
  final i0.Value<int> port;
  final i0.Value<int> dpi;
  final i0.Value<int> maxWidthUm;
  final i0.Value<String> textRenderMode;
  final i0.Value<String?> residentUnicodeFontName;
  final i0.Value<bool> isActive;
  final i0.Value<DateTime> updatedAt;
  final i0.Value<int> rowid;
  const PrintersTableCompanion({
    this.id = const i0.Value.absent(),
    this.name = const i0.Value.absent(),
    this.model = const i0.Value.absent(),
    this.protocolId = const i0.Value.absent(),
    this.transportType = const i0.Value.absent(),
    this.host = const i0.Value.absent(),
    this.port = const i0.Value.absent(),
    this.dpi = const i0.Value.absent(),
    this.maxWidthUm = const i0.Value.absent(),
    this.textRenderMode = const i0.Value.absent(),
    this.residentUnicodeFontName = const i0.Value.absent(),
    this.isActive = const i0.Value.absent(),
    this.updatedAt = const i0.Value.absent(),
    this.rowid = const i0.Value.absent(),
  });
  PrintersTableCompanion.insert({
    required String id,
    required String name,
    this.model = const i0.Value.absent(),
    required String protocolId,
    this.transportType = const i0.Value.absent(),
    this.host = const i0.Value.absent(),
    this.port = const i0.Value.absent(),
    this.dpi = const i0.Value.absent(),
    this.maxWidthUm = const i0.Value.absent(),
    this.textRenderMode = const i0.Value.absent(),
    this.residentUnicodeFontName = const i0.Value.absent(),
    this.isActive = const i0.Value.absent(),
    required DateTime updatedAt,
    this.rowid = const i0.Value.absent(),
  }) : id = i0.Value(id),
       name = i0.Value(name),
       protocolId = i0.Value(protocolId),
       updatedAt = i0.Value(updatedAt);
  static i0.Insertable<i1.PrintersTableData> custom({
    i0.Expression<String>? id,
    i0.Expression<String>? name,
    i0.Expression<String>? model,
    i0.Expression<String>? protocolId,
    i0.Expression<String>? transportType,
    i0.Expression<String>? host,
    i0.Expression<int>? port,
    i0.Expression<int>? dpi,
    i0.Expression<int>? maxWidthUm,
    i0.Expression<String>? textRenderMode,
    i0.Expression<String>? residentUnicodeFontName,
    i0.Expression<bool>? isActive,
    i0.Expression<DateTime>? updatedAt,
    i0.Expression<int>? rowid,
  }) {
    return i0.RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (model != null) 'model': model,
      if (protocolId != null) 'protocol_id': protocolId,
      if (transportType != null) 'transport_type': transportType,
      if (host != null) 'host': host,
      if (port != null) 'port': port,
      if (dpi != null) 'dpi': dpi,
      if (maxWidthUm != null) 'max_width_um': maxWidthUm,
      if (textRenderMode != null) 'text_render_mode': textRenderMode,
      if (residentUnicodeFontName != null)
        'resident_unicode_font_name': residentUnicodeFontName,
      if (isActive != null) 'is_active': isActive,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  i1.PrintersTableCompanion copyWith({
    i0.Value<String>? id,
    i0.Value<String>? name,
    i0.Value<String>? model,
    i0.Value<String>? protocolId,
    i0.Value<String>? transportType,
    i0.Value<String>? host,
    i0.Value<int>? port,
    i0.Value<int>? dpi,
    i0.Value<int>? maxWidthUm,
    i0.Value<String>? textRenderMode,
    i0.Value<String?>? residentUnicodeFontName,
    i0.Value<bool>? isActive,
    i0.Value<DateTime>? updatedAt,
    i0.Value<int>? rowid,
  }) {
    return i1.PrintersTableCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      model: model ?? this.model,
      protocolId: protocolId ?? this.protocolId,
      transportType: transportType ?? this.transportType,
      host: host ?? this.host,
      port: port ?? this.port,
      dpi: dpi ?? this.dpi,
      maxWidthUm: maxWidthUm ?? this.maxWidthUm,
      textRenderMode: textRenderMode ?? this.textRenderMode,
      residentUnicodeFontName:
          residentUnicodeFontName ?? this.residentUnicodeFontName,
      isActive: isActive ?? this.isActive,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, i0.Expression> toColumns(bool nullToAbsent) {
    final map = <String, i0.Expression>{};
    if (id.present) {
      map['id'] = i0.Variable<String>(id.value);
    }
    if (name.present) {
      map['name'] = i0.Variable<String>(name.value);
    }
    if (model.present) {
      map['model'] = i0.Variable<String>(model.value);
    }
    if (protocolId.present) {
      map['protocol_id'] = i0.Variable<String>(protocolId.value);
    }
    if (transportType.present) {
      map['transport_type'] = i0.Variable<String>(transportType.value);
    }
    if (host.present) {
      map['host'] = i0.Variable<String>(host.value);
    }
    if (port.present) {
      map['port'] = i0.Variable<int>(port.value);
    }
    if (dpi.present) {
      map['dpi'] = i0.Variable<int>(dpi.value);
    }
    if (maxWidthUm.present) {
      map['max_width_um'] = i0.Variable<int>(maxWidthUm.value);
    }
    if (textRenderMode.present) {
      map['text_render_mode'] = i0.Variable<String>(textRenderMode.value);
    }
    if (residentUnicodeFontName.present) {
      map['resident_unicode_font_name'] = i0.Variable<String>(
        residentUnicodeFontName.value,
      );
    }
    if (isActive.present) {
      map['is_active'] = i0.Variable<bool>(isActive.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = i0.Variable<DateTime>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = i0.Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PrintersTableCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('model: $model, ')
          ..write('protocolId: $protocolId, ')
          ..write('transportType: $transportType, ')
          ..write('host: $host, ')
          ..write('port: $port, ')
          ..write('dpi: $dpi, ')
          ..write('maxWidthUm: $maxWidthUm, ')
          ..write('textRenderMode: $textRenderMode, ')
          ..write('residentUnicodeFontName: $residentUnicodeFontName, ')
          ..write('isActive: $isActive, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $BaseTemplatesTableTable extends i2.BaseTemplatesTable
    with i0.TableInfo<$BaseTemplatesTableTable, i1.BaseTemplatesTableData> {
  @override
  final i0.GeneratedDatabase attachedDatabase;
  final String? _alias;
  $BaseTemplatesTableTable(this.attachedDatabase, [this._alias]);
  static const i0.VerificationMeta _idMeta = const i0.VerificationMeta('id');
  @override
  late final i0.GeneratedColumn<String> id = i0.GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: i0.DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const i0.VerificationMeta _nameMeta = const i0.VerificationMeta(
    'name',
  );
  @override
  late final i0.GeneratedColumn<String> name = i0.GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: i0.DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const i0.VerificationMeta _descriptionMeta = const i0.VerificationMeta(
    'description',
  );
  @override
  late final i0.GeneratedColumn<String> description =
      i0.GeneratedColumn<String>(
        'description',
        aliasedName,
        false,
        type: i0.DriftSqlType.string,
        requiredDuringInsert: false,
        defaultValue: const i3.Constant(''),
      );
  static const i0.VerificationMeta _defaultPrinterIdMeta =
      const i0.VerificationMeta('defaultPrinterId');
  @override
  late final i0.GeneratedColumn<String> defaultPrinterId =
      i0.GeneratedColumn<String>(
        'default_printer_id',
        aliasedName,
        true,
        type: i0.DriftSqlType.string,
        requiredDuringInsert: false,
        defaultConstraints: i0.GeneratedColumn.constraintIsAlways(
          'REFERENCES printers (id) ON DELETE SET NULL',
        ),
      );
  static const i0.VerificationMeta _mediaSpecJsonMeta =
      const i0.VerificationMeta('mediaSpecJson');
  @override
  late final i0.GeneratedColumn<String> mediaSpecJson =
      i0.GeneratedColumn<String>(
        'media_spec_json',
        aliasedName,
        false,
        type: i0.DriftSqlType.string,
        requiredDuringInsert: true,
      );
  static const i0.VerificationMeta _elementsJsonMeta =
      const i0.VerificationMeta('elementsJson');
  @override
  late final i0.GeneratedColumn<String> elementsJson =
      i0.GeneratedColumn<String>(
        'elements_json',
        aliasedName,
        false,
        type: i0.DriftSqlType.string,
        requiredDuringInsert: true,
      );
  static const i0.VerificationMeta _elementOrderJsonMeta =
      const i0.VerificationMeta('elementOrderJson');
  @override
  late final i0.GeneratedColumn<String> elementOrderJson =
      i0.GeneratedColumn<String>(
        'element_order_json',
        aliasedName,
        false,
        type: i0.DriftSqlType.string,
        requiredDuringInsert: true,
      );
  static const i0.VerificationMeta _defaultFieldValuesJsonMeta =
      const i0.VerificationMeta('defaultFieldValuesJson');
  @override
  late final i0.GeneratedColumn<String> defaultFieldValuesJson =
      i0.GeneratedColumn<String>(
        'default_field_values_json',
        aliasedName,
        false,
        type: i0.DriftSqlType.string,
        requiredDuringInsert: false,
        defaultValue: const i3.Constant('{}'),
      );
  static const i0.VerificationMeta _counterDefaultsJsonMeta =
      const i0.VerificationMeta('counterDefaultsJson');
  @override
  late final i0.GeneratedColumn<String> counterDefaultsJson =
      i0.GeneratedColumn<String>(
        'counter_defaults_json',
        aliasedName,
        false,
        type: i0.DriftSqlType.string,
        requiredDuringInsert: false,
        defaultValue: const i3.Constant('{}'),
      );
  static const i0.VerificationMeta _computedFieldsJsonMeta =
      const i0.VerificationMeta('computedFieldsJson');
  @override
  late final i0.GeneratedColumn<String> computedFieldsJson =
      i0.GeneratedColumn<String>(
        'computed_fields_json',
        aliasedName,
        false,
        type: i0.DriftSqlType.string,
        requiredDuringInsert: false,
        defaultValue: const i3.Constant('{}'),
      );
  static const i0.VerificationMeta _historyVisibleFieldsJsonMeta =
      const i0.VerificationMeta('historyVisibleFieldsJson');
  @override
  late final i0.GeneratedColumn<String> historyVisibleFieldsJson =
      i0.GeneratedColumn<String>(
        'history_visible_fields_json',
        aliasedName,
        false,
        type: i0.DriftSqlType.string,
        requiredDuringInsert: false,
        defaultValue: const i3.Constant('[]'),
      );
  static const i0.VerificationMeta _versionMeta = const i0.VerificationMeta(
    'version',
  );
  @override
  late final i0.GeneratedColumn<int> version = i0.GeneratedColumn<int>(
    'version',
    aliasedName,
    false,
    type: i0.DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const i3.Constant(1),
  );
  static const i0.VerificationMeta _createdAtMeta = const i0.VerificationMeta(
    'createdAt',
  );
  @override
  late final i0.GeneratedColumn<DateTime> createdAt =
      i0.GeneratedColumn<DateTime>(
        'created_at',
        aliasedName,
        false,
        type: i0.DriftSqlType.dateTime,
        requiredDuringInsert: true,
      );
  static const i0.VerificationMeta _updatedAtMeta = const i0.VerificationMeta(
    'updatedAt',
  );
  @override
  late final i0.GeneratedColumn<DateTime> updatedAt =
      i0.GeneratedColumn<DateTime>(
        'updated_at',
        aliasedName,
        false,
        type: i0.DriftSqlType.dateTime,
        requiredDuringInsert: true,
      );
  @override
  List<i0.GeneratedColumn> get $columns => [
    id,
    name,
    description,
    defaultPrinterId,
    mediaSpecJson,
    elementsJson,
    elementOrderJson,
    defaultFieldValuesJson,
    counterDefaultsJson,
    computedFieldsJson,
    historyVisibleFieldsJson,
    version,
    createdAt,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'base_templates';
  @override
  i0.VerificationContext validateIntegrity(
    i0.Insertable<i1.BaseTemplatesTableData> instance, {
    bool isInserting = false,
  }) {
    final context = i0.VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('description')) {
      context.handle(
        _descriptionMeta,
        description.isAcceptableOrUnknown(
          data['description']!,
          _descriptionMeta,
        ),
      );
    }
    if (data.containsKey('default_printer_id')) {
      context.handle(
        _defaultPrinterIdMeta,
        defaultPrinterId.isAcceptableOrUnknown(
          data['default_printer_id']!,
          _defaultPrinterIdMeta,
        ),
      );
    }
    if (data.containsKey('media_spec_json')) {
      context.handle(
        _mediaSpecJsonMeta,
        mediaSpecJson.isAcceptableOrUnknown(
          data['media_spec_json']!,
          _mediaSpecJsonMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_mediaSpecJsonMeta);
    }
    if (data.containsKey('elements_json')) {
      context.handle(
        _elementsJsonMeta,
        elementsJson.isAcceptableOrUnknown(
          data['elements_json']!,
          _elementsJsonMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_elementsJsonMeta);
    }
    if (data.containsKey('element_order_json')) {
      context.handle(
        _elementOrderJsonMeta,
        elementOrderJson.isAcceptableOrUnknown(
          data['element_order_json']!,
          _elementOrderJsonMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_elementOrderJsonMeta);
    }
    if (data.containsKey('default_field_values_json')) {
      context.handle(
        _defaultFieldValuesJsonMeta,
        defaultFieldValuesJson.isAcceptableOrUnknown(
          data['default_field_values_json']!,
          _defaultFieldValuesJsonMeta,
        ),
      );
    }
    if (data.containsKey('counter_defaults_json')) {
      context.handle(
        _counterDefaultsJsonMeta,
        counterDefaultsJson.isAcceptableOrUnknown(
          data['counter_defaults_json']!,
          _counterDefaultsJsonMeta,
        ),
      );
    }
    if (data.containsKey('computed_fields_json')) {
      context.handle(
        _computedFieldsJsonMeta,
        computedFieldsJson.isAcceptableOrUnknown(
          data['computed_fields_json']!,
          _computedFieldsJsonMeta,
        ),
      );
    }
    if (data.containsKey('history_visible_fields_json')) {
      context.handle(
        _historyVisibleFieldsJsonMeta,
        historyVisibleFieldsJson.isAcceptableOrUnknown(
          data['history_visible_fields_json']!,
          _historyVisibleFieldsJsonMeta,
        ),
      );
    }
    if (data.containsKey('version')) {
      context.handle(
        _versionMeta,
        version.isAcceptableOrUnknown(data['version']!, _versionMeta),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    return context;
  }

  @override
  Set<i0.GeneratedColumn> get $primaryKey => {id};
  @override
  i1.BaseTemplatesTableData map(
    Map<String, dynamic> data, {
    String? tablePrefix,
  }) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return i1.BaseTemplatesTableData(
      id: attachedDatabase.typeMapping.read(
        i0.DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        i0.DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      description: attachedDatabase.typeMapping.read(
        i0.DriftSqlType.string,
        data['${effectivePrefix}description'],
      )!,
      defaultPrinterId: attachedDatabase.typeMapping.read(
        i0.DriftSqlType.string,
        data['${effectivePrefix}default_printer_id'],
      ),
      mediaSpecJson: attachedDatabase.typeMapping.read(
        i0.DriftSqlType.string,
        data['${effectivePrefix}media_spec_json'],
      )!,
      elementsJson: attachedDatabase.typeMapping.read(
        i0.DriftSqlType.string,
        data['${effectivePrefix}elements_json'],
      )!,
      elementOrderJson: attachedDatabase.typeMapping.read(
        i0.DriftSqlType.string,
        data['${effectivePrefix}element_order_json'],
      )!,
      defaultFieldValuesJson: attachedDatabase.typeMapping.read(
        i0.DriftSqlType.string,
        data['${effectivePrefix}default_field_values_json'],
      )!,
      counterDefaultsJson: attachedDatabase.typeMapping.read(
        i0.DriftSqlType.string,
        data['${effectivePrefix}counter_defaults_json'],
      )!,
      computedFieldsJson: attachedDatabase.typeMapping.read(
        i0.DriftSqlType.string,
        data['${effectivePrefix}computed_fields_json'],
      )!,
      historyVisibleFieldsJson: attachedDatabase.typeMapping.read(
        i0.DriftSqlType.string,
        data['${effectivePrefix}history_visible_fields_json'],
      )!,
      version: attachedDatabase.typeMapping.read(
        i0.DriftSqlType.int,
        data['${effectivePrefix}version'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        i0.DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        i0.DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $BaseTemplatesTableTable createAlias(String alias) {
    return $BaseTemplatesTableTable(attachedDatabase, alias);
  }
}

class BaseTemplatesTableData extends i0.DataClass
    implements i0.Insertable<i1.BaseTemplatesTableData> {
  final String id;
  final String name;
  final String description;
  final String? defaultPrinterId;
  final String mediaSpecJson;
  final String elementsJson;
  final String elementOrderJson;
  final String defaultFieldValuesJson;
  final String counterDefaultsJson;
  final String computedFieldsJson;
  final String historyVisibleFieldsJson;
  final int version;
  final DateTime createdAt;
  final DateTime updatedAt;
  const BaseTemplatesTableData({
    required this.id,
    required this.name,
    required this.description,
    this.defaultPrinterId,
    required this.mediaSpecJson,
    required this.elementsJson,
    required this.elementOrderJson,
    required this.defaultFieldValuesJson,
    required this.counterDefaultsJson,
    required this.computedFieldsJson,
    required this.historyVisibleFieldsJson,
    required this.version,
    required this.createdAt,
    required this.updatedAt,
  });
  @override
  Map<String, i0.Expression> toColumns(bool nullToAbsent) {
    final map = <String, i0.Expression>{};
    map['id'] = i0.Variable<String>(id);
    map['name'] = i0.Variable<String>(name);
    map['description'] = i0.Variable<String>(description);
    if (!nullToAbsent || defaultPrinterId != null) {
      map['default_printer_id'] = i0.Variable<String>(defaultPrinterId);
    }
    map['media_spec_json'] = i0.Variable<String>(mediaSpecJson);
    map['elements_json'] = i0.Variable<String>(elementsJson);
    map['element_order_json'] = i0.Variable<String>(elementOrderJson);
    map['default_field_values_json'] = i0.Variable<String>(
      defaultFieldValuesJson,
    );
    map['counter_defaults_json'] = i0.Variable<String>(counterDefaultsJson);
    map['computed_fields_json'] = i0.Variable<String>(computedFieldsJson);
    map['history_visible_fields_json'] = i0.Variable<String>(
      historyVisibleFieldsJson,
    );
    map['version'] = i0.Variable<int>(version);
    map['created_at'] = i0.Variable<DateTime>(createdAt);
    map['updated_at'] = i0.Variable<DateTime>(updatedAt);
    return map;
  }

  i1.BaseTemplatesTableCompanion toCompanion(bool nullToAbsent) {
    return i1.BaseTemplatesTableCompanion(
      id: i0.Value(id),
      name: i0.Value(name),
      description: i0.Value(description),
      defaultPrinterId: defaultPrinterId == null && nullToAbsent
          ? const i0.Value.absent()
          : i0.Value(defaultPrinterId),
      mediaSpecJson: i0.Value(mediaSpecJson),
      elementsJson: i0.Value(elementsJson),
      elementOrderJson: i0.Value(elementOrderJson),
      defaultFieldValuesJson: i0.Value(defaultFieldValuesJson),
      counterDefaultsJson: i0.Value(counterDefaultsJson),
      computedFieldsJson: i0.Value(computedFieldsJson),
      historyVisibleFieldsJson: i0.Value(historyVisibleFieldsJson),
      version: i0.Value(version),
      createdAt: i0.Value(createdAt),
      updatedAt: i0.Value(updatedAt),
    );
  }

  factory BaseTemplatesTableData.fromJson(
    Map<String, dynamic> json, {
    i0.ValueSerializer? serializer,
  }) {
    serializer ??= i0.driftRuntimeOptions.defaultSerializer;
    return BaseTemplatesTableData(
      id: serializer.fromJson<String>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      description: serializer.fromJson<String>(json['description']),
      defaultPrinterId: serializer.fromJson<String?>(json['defaultPrinterId']),
      mediaSpecJson: serializer.fromJson<String>(json['mediaSpecJson']),
      elementsJson: serializer.fromJson<String>(json['elementsJson']),
      elementOrderJson: serializer.fromJson<String>(json['elementOrderJson']),
      defaultFieldValuesJson: serializer.fromJson<String>(
        json['defaultFieldValuesJson'],
      ),
      counterDefaultsJson: serializer.fromJson<String>(
        json['counterDefaultsJson'],
      ),
      computedFieldsJson: serializer.fromJson<String>(
        json['computedFieldsJson'],
      ),
      historyVisibleFieldsJson: serializer.fromJson<String>(
        json['historyVisibleFieldsJson'],
      ),
      version: serializer.fromJson<int>(json['version']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({i0.ValueSerializer? serializer}) {
    serializer ??= i0.driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'name': serializer.toJson<String>(name),
      'description': serializer.toJson<String>(description),
      'defaultPrinterId': serializer.toJson<String?>(defaultPrinterId),
      'mediaSpecJson': serializer.toJson<String>(mediaSpecJson),
      'elementsJson': serializer.toJson<String>(elementsJson),
      'elementOrderJson': serializer.toJson<String>(elementOrderJson),
      'defaultFieldValuesJson': serializer.toJson<String>(
        defaultFieldValuesJson,
      ),
      'counterDefaultsJson': serializer.toJson<String>(counterDefaultsJson),
      'computedFieldsJson': serializer.toJson<String>(computedFieldsJson),
      'historyVisibleFieldsJson': serializer.toJson<String>(
        historyVisibleFieldsJson,
      ),
      'version': serializer.toJson<int>(version),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  i1.BaseTemplatesTableData copyWith({
    String? id,
    String? name,
    String? description,
    i0.Value<String?> defaultPrinterId = const i0.Value.absent(),
    String? mediaSpecJson,
    String? elementsJson,
    String? elementOrderJson,
    String? defaultFieldValuesJson,
    String? counterDefaultsJson,
    String? computedFieldsJson,
    String? historyVisibleFieldsJson,
    int? version,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) => i1.BaseTemplatesTableData(
    id: id ?? this.id,
    name: name ?? this.name,
    description: description ?? this.description,
    defaultPrinterId: defaultPrinterId.present
        ? defaultPrinterId.value
        : this.defaultPrinterId,
    mediaSpecJson: mediaSpecJson ?? this.mediaSpecJson,
    elementsJson: elementsJson ?? this.elementsJson,
    elementOrderJson: elementOrderJson ?? this.elementOrderJson,
    defaultFieldValuesJson:
        defaultFieldValuesJson ?? this.defaultFieldValuesJson,
    counterDefaultsJson: counterDefaultsJson ?? this.counterDefaultsJson,
    computedFieldsJson: computedFieldsJson ?? this.computedFieldsJson,
    historyVisibleFieldsJson:
        historyVisibleFieldsJson ?? this.historyVisibleFieldsJson,
    version: version ?? this.version,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  BaseTemplatesTableData copyWithCompanion(
    i1.BaseTemplatesTableCompanion data,
  ) {
    return BaseTemplatesTableData(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      description: data.description.present
          ? data.description.value
          : this.description,
      defaultPrinterId: data.defaultPrinterId.present
          ? data.defaultPrinterId.value
          : this.defaultPrinterId,
      mediaSpecJson: data.mediaSpecJson.present
          ? data.mediaSpecJson.value
          : this.mediaSpecJson,
      elementsJson: data.elementsJson.present
          ? data.elementsJson.value
          : this.elementsJson,
      elementOrderJson: data.elementOrderJson.present
          ? data.elementOrderJson.value
          : this.elementOrderJson,
      defaultFieldValuesJson: data.defaultFieldValuesJson.present
          ? data.defaultFieldValuesJson.value
          : this.defaultFieldValuesJson,
      counterDefaultsJson: data.counterDefaultsJson.present
          ? data.counterDefaultsJson.value
          : this.counterDefaultsJson,
      computedFieldsJson: data.computedFieldsJson.present
          ? data.computedFieldsJson.value
          : this.computedFieldsJson,
      historyVisibleFieldsJson: data.historyVisibleFieldsJson.present
          ? data.historyVisibleFieldsJson.value
          : this.historyVisibleFieldsJson,
      version: data.version.present ? data.version.value : this.version,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('BaseTemplatesTableData(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('description: $description, ')
          ..write('defaultPrinterId: $defaultPrinterId, ')
          ..write('mediaSpecJson: $mediaSpecJson, ')
          ..write('elementsJson: $elementsJson, ')
          ..write('elementOrderJson: $elementOrderJson, ')
          ..write('defaultFieldValuesJson: $defaultFieldValuesJson, ')
          ..write('counterDefaultsJson: $counterDefaultsJson, ')
          ..write('computedFieldsJson: $computedFieldsJson, ')
          ..write('historyVisibleFieldsJson: $historyVisibleFieldsJson, ')
          ..write('version: $version, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    name,
    description,
    defaultPrinterId,
    mediaSpecJson,
    elementsJson,
    elementOrderJson,
    defaultFieldValuesJson,
    counterDefaultsJson,
    computedFieldsJson,
    historyVisibleFieldsJson,
    version,
    createdAt,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is i1.BaseTemplatesTableData &&
          other.id == this.id &&
          other.name == this.name &&
          other.description == this.description &&
          other.defaultPrinterId == this.defaultPrinterId &&
          other.mediaSpecJson == this.mediaSpecJson &&
          other.elementsJson == this.elementsJson &&
          other.elementOrderJson == this.elementOrderJson &&
          other.defaultFieldValuesJson == this.defaultFieldValuesJson &&
          other.counterDefaultsJson == this.counterDefaultsJson &&
          other.computedFieldsJson == this.computedFieldsJson &&
          other.historyVisibleFieldsJson == this.historyVisibleFieldsJson &&
          other.version == this.version &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt);
}

class BaseTemplatesTableCompanion
    extends i0.UpdateCompanion<i1.BaseTemplatesTableData> {
  final i0.Value<String> id;
  final i0.Value<String> name;
  final i0.Value<String> description;
  final i0.Value<String?> defaultPrinterId;
  final i0.Value<String> mediaSpecJson;
  final i0.Value<String> elementsJson;
  final i0.Value<String> elementOrderJson;
  final i0.Value<String> defaultFieldValuesJson;
  final i0.Value<String> counterDefaultsJson;
  final i0.Value<String> computedFieldsJson;
  final i0.Value<String> historyVisibleFieldsJson;
  final i0.Value<int> version;
  final i0.Value<DateTime> createdAt;
  final i0.Value<DateTime> updatedAt;
  final i0.Value<int> rowid;
  const BaseTemplatesTableCompanion({
    this.id = const i0.Value.absent(),
    this.name = const i0.Value.absent(),
    this.description = const i0.Value.absent(),
    this.defaultPrinterId = const i0.Value.absent(),
    this.mediaSpecJson = const i0.Value.absent(),
    this.elementsJson = const i0.Value.absent(),
    this.elementOrderJson = const i0.Value.absent(),
    this.defaultFieldValuesJson = const i0.Value.absent(),
    this.counterDefaultsJson = const i0.Value.absent(),
    this.computedFieldsJson = const i0.Value.absent(),
    this.historyVisibleFieldsJson = const i0.Value.absent(),
    this.version = const i0.Value.absent(),
    this.createdAt = const i0.Value.absent(),
    this.updatedAt = const i0.Value.absent(),
    this.rowid = const i0.Value.absent(),
  });
  BaseTemplatesTableCompanion.insert({
    required String id,
    required String name,
    this.description = const i0.Value.absent(),
    this.defaultPrinterId = const i0.Value.absent(),
    required String mediaSpecJson,
    required String elementsJson,
    required String elementOrderJson,
    this.defaultFieldValuesJson = const i0.Value.absent(),
    this.counterDefaultsJson = const i0.Value.absent(),
    this.computedFieldsJson = const i0.Value.absent(),
    this.historyVisibleFieldsJson = const i0.Value.absent(),
    this.version = const i0.Value.absent(),
    required DateTime createdAt,
    required DateTime updatedAt,
    this.rowid = const i0.Value.absent(),
  }) : id = i0.Value(id),
       name = i0.Value(name),
       mediaSpecJson = i0.Value(mediaSpecJson),
       elementsJson = i0.Value(elementsJson),
       elementOrderJson = i0.Value(elementOrderJson),
       createdAt = i0.Value(createdAt),
       updatedAt = i0.Value(updatedAt);
  static i0.Insertable<i1.BaseTemplatesTableData> custom({
    i0.Expression<String>? id,
    i0.Expression<String>? name,
    i0.Expression<String>? description,
    i0.Expression<String>? defaultPrinterId,
    i0.Expression<String>? mediaSpecJson,
    i0.Expression<String>? elementsJson,
    i0.Expression<String>? elementOrderJson,
    i0.Expression<String>? defaultFieldValuesJson,
    i0.Expression<String>? counterDefaultsJson,
    i0.Expression<String>? computedFieldsJson,
    i0.Expression<String>? historyVisibleFieldsJson,
    i0.Expression<int>? version,
    i0.Expression<DateTime>? createdAt,
    i0.Expression<DateTime>? updatedAt,
    i0.Expression<int>? rowid,
  }) {
    return i0.RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (description != null) 'description': description,
      if (defaultPrinterId != null) 'default_printer_id': defaultPrinterId,
      if (mediaSpecJson != null) 'media_spec_json': mediaSpecJson,
      if (elementsJson != null) 'elements_json': elementsJson,
      if (elementOrderJson != null) 'element_order_json': elementOrderJson,
      if (defaultFieldValuesJson != null)
        'default_field_values_json': defaultFieldValuesJson,
      if (counterDefaultsJson != null)
        'counter_defaults_json': counterDefaultsJson,
      if (computedFieldsJson != null)
        'computed_fields_json': computedFieldsJson,
      if (historyVisibleFieldsJson != null)
        'history_visible_fields_json': historyVisibleFieldsJson,
      if (version != null) 'version': version,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  i1.BaseTemplatesTableCompanion copyWith({
    i0.Value<String>? id,
    i0.Value<String>? name,
    i0.Value<String>? description,
    i0.Value<String?>? defaultPrinterId,
    i0.Value<String>? mediaSpecJson,
    i0.Value<String>? elementsJson,
    i0.Value<String>? elementOrderJson,
    i0.Value<String>? defaultFieldValuesJson,
    i0.Value<String>? counterDefaultsJson,
    i0.Value<String>? computedFieldsJson,
    i0.Value<String>? historyVisibleFieldsJson,
    i0.Value<int>? version,
    i0.Value<DateTime>? createdAt,
    i0.Value<DateTime>? updatedAt,
    i0.Value<int>? rowid,
  }) {
    return i1.BaseTemplatesTableCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      defaultPrinterId: defaultPrinterId ?? this.defaultPrinterId,
      mediaSpecJson: mediaSpecJson ?? this.mediaSpecJson,
      elementsJson: elementsJson ?? this.elementsJson,
      elementOrderJson: elementOrderJson ?? this.elementOrderJson,
      defaultFieldValuesJson:
          defaultFieldValuesJson ?? this.defaultFieldValuesJson,
      counterDefaultsJson: counterDefaultsJson ?? this.counterDefaultsJson,
      computedFieldsJson: computedFieldsJson ?? this.computedFieldsJson,
      historyVisibleFieldsJson:
          historyVisibleFieldsJson ?? this.historyVisibleFieldsJson,
      version: version ?? this.version,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, i0.Expression> toColumns(bool nullToAbsent) {
    final map = <String, i0.Expression>{};
    if (id.present) {
      map['id'] = i0.Variable<String>(id.value);
    }
    if (name.present) {
      map['name'] = i0.Variable<String>(name.value);
    }
    if (description.present) {
      map['description'] = i0.Variable<String>(description.value);
    }
    if (defaultPrinterId.present) {
      map['default_printer_id'] = i0.Variable<String>(defaultPrinterId.value);
    }
    if (mediaSpecJson.present) {
      map['media_spec_json'] = i0.Variable<String>(mediaSpecJson.value);
    }
    if (elementsJson.present) {
      map['elements_json'] = i0.Variable<String>(elementsJson.value);
    }
    if (elementOrderJson.present) {
      map['element_order_json'] = i0.Variable<String>(elementOrderJson.value);
    }
    if (defaultFieldValuesJson.present) {
      map['default_field_values_json'] = i0.Variable<String>(
        defaultFieldValuesJson.value,
      );
    }
    if (counterDefaultsJson.present) {
      map['counter_defaults_json'] = i0.Variable<String>(
        counterDefaultsJson.value,
      );
    }
    if (computedFieldsJson.present) {
      map['computed_fields_json'] = i0.Variable<String>(
        computedFieldsJson.value,
      );
    }
    if (historyVisibleFieldsJson.present) {
      map['history_visible_fields_json'] = i0.Variable<String>(
        historyVisibleFieldsJson.value,
      );
    }
    if (version.present) {
      map['version'] = i0.Variable<int>(version.value);
    }
    if (createdAt.present) {
      map['created_at'] = i0.Variable<DateTime>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = i0.Variable<DateTime>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = i0.Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('BaseTemplatesTableCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('description: $description, ')
          ..write('defaultPrinterId: $defaultPrinterId, ')
          ..write('mediaSpecJson: $mediaSpecJson, ')
          ..write('elementsJson: $elementsJson, ')
          ..write('elementOrderJson: $elementOrderJson, ')
          ..write('defaultFieldValuesJson: $defaultFieldValuesJson, ')
          ..write('counterDefaultsJson: $counterDefaultsJson, ')
          ..write('computedFieldsJson: $computedFieldsJson, ')
          ..write('historyVisibleFieldsJson: $historyVisibleFieldsJson, ')
          ..write('version: $version, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ProductVariantsTableTable extends i2.ProductVariantsTable
    with i0.TableInfo<$ProductVariantsTableTable, i1.ProductVariantsTableData> {
  @override
  final i0.GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ProductVariantsTableTable(this.attachedDatabase, [this._alias]);
  static const i0.VerificationMeta _idMeta = const i0.VerificationMeta('id');
  @override
  late final i0.GeneratedColumn<String> id = i0.GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: i0.DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const i0.VerificationMeta _baseTemplateIdMeta =
      const i0.VerificationMeta('baseTemplateId');
  @override
  late final i0.GeneratedColumn<String> baseTemplateId =
      i0.GeneratedColumn<String>(
        'base_template_id',
        aliasedName,
        false,
        type: i0.DriftSqlType.string,
        requiredDuringInsert: true,
        defaultConstraints: i0.GeneratedColumn.constraintIsAlways(
          'REFERENCES base_templates (id) ON DELETE CASCADE',
        ),
      );
  static const i0.VerificationMeta _skuMeta = const i0.VerificationMeta('sku');
  @override
  late final i0.GeneratedColumn<String> sku = i0.GeneratedColumn<String>(
    'sku',
    aliasedName,
    false,
    type: i0.DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const i0.VerificationMeta _nameMeta = const i0.VerificationMeta(
    'name',
  );
  @override
  late final i0.GeneratedColumn<String> name = i0.GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: i0.DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const i0.VerificationMeta _defaultPrinterIdOverrideMeta =
      const i0.VerificationMeta('defaultPrinterIdOverride');
  @override
  late final i0.GeneratedColumn<String> defaultPrinterIdOverride =
      i0.GeneratedColumn<String>(
        'default_printer_id_override',
        aliasedName,
        true,
        type: i0.DriftSqlType.string,
        requiredDuringInsert: false,
        defaultConstraints: i0.GeneratedColumn.constraintIsAlways(
          'REFERENCES printers (id) ON DELETE SET NULL',
        ),
      );
  static const i0.VerificationMeta _fieldValuesJsonMeta =
      const i0.VerificationMeta('fieldValuesJson');
  @override
  late final i0.GeneratedColumn<String> fieldValuesJson =
      i0.GeneratedColumn<String>(
        'field_values_json',
        aliasedName,
        false,
        type: i0.DriftSqlType.string,
        requiredDuringInsert: false,
        defaultValue: const i3.Constant('{}'),
      );
  static const i0.VerificationMeta _overridesJsonMeta =
      const i0.VerificationMeta('overridesJson');
  @override
  late final i0.GeneratedColumn<String> overridesJson =
      i0.GeneratedColumn<String>(
        'overrides_json',
        aliasedName,
        false,
        type: i0.DriftSqlType.string,
        requiredDuringInsert: false,
        defaultValue: const i3.Constant('{}'),
      );
  static const i0.VerificationMeta _hiddenElementIdsJsonMeta =
      const i0.VerificationMeta('hiddenElementIdsJson');
  @override
  late final i0.GeneratedColumn<String> hiddenElementIdsJson =
      i0.GeneratedColumn<String>(
        'hidden_element_ids_json',
        aliasedName,
        false,
        type: i0.DriftSqlType.string,
        requiredDuringInsert: false,
        defaultValue: const i3.Constant('[]'),
      );
  static const i0.VerificationMeta _addedElementsJsonMeta =
      const i0.VerificationMeta('addedElementsJson');
  @override
  late final i0.GeneratedColumn<String> addedElementsJson =
      i0.GeneratedColumn<String>(
        'added_elements_json',
        aliasedName,
        false,
        type: i0.DriftSqlType.string,
        requiredDuringInsert: false,
        defaultValue: const i3.Constant('{}'),
      );
  static const i0.VerificationMeta _elementOrderOverrideJsonMeta =
      const i0.VerificationMeta('elementOrderOverrideJson');
  @override
  late final i0.GeneratedColumn<String> elementOrderOverrideJson =
      i0.GeneratedColumn<String>(
        'element_order_override_json',
        aliasedName,
        true,
        type: i0.DriftSqlType.string,
        requiredDuringInsert: false,
      );
  static const i0.VerificationMeta _versionMeta = const i0.VerificationMeta(
    'version',
  );
  @override
  late final i0.GeneratedColumn<int> version = i0.GeneratedColumn<int>(
    'version',
    aliasedName,
    false,
    type: i0.DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const i3.Constant(1),
  );
  static const i0.VerificationMeta _createdAtMeta = const i0.VerificationMeta(
    'createdAt',
  );
  @override
  late final i0.GeneratedColumn<DateTime> createdAt =
      i0.GeneratedColumn<DateTime>(
        'created_at',
        aliasedName,
        false,
        type: i0.DriftSqlType.dateTime,
        requiredDuringInsert: true,
      );
  static const i0.VerificationMeta _updatedAtMeta = const i0.VerificationMeta(
    'updatedAt',
  );
  @override
  late final i0.GeneratedColumn<DateTime> updatedAt =
      i0.GeneratedColumn<DateTime>(
        'updated_at',
        aliasedName,
        false,
        type: i0.DriftSqlType.dateTime,
        requiredDuringInsert: true,
      );
  @override
  List<i0.GeneratedColumn> get $columns => [
    id,
    baseTemplateId,
    sku,
    name,
    defaultPrinterIdOverride,
    fieldValuesJson,
    overridesJson,
    hiddenElementIdsJson,
    addedElementsJson,
    elementOrderOverrideJson,
    version,
    createdAt,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'product_variants';
  @override
  i0.VerificationContext validateIntegrity(
    i0.Insertable<i1.ProductVariantsTableData> instance, {
    bool isInserting = false,
  }) {
    final context = i0.VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('base_template_id')) {
      context.handle(
        _baseTemplateIdMeta,
        baseTemplateId.isAcceptableOrUnknown(
          data['base_template_id']!,
          _baseTemplateIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_baseTemplateIdMeta);
    }
    if (data.containsKey('sku')) {
      context.handle(
        _skuMeta,
        sku.isAcceptableOrUnknown(data['sku']!, _skuMeta),
      );
    } else if (isInserting) {
      context.missing(_skuMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('default_printer_id_override')) {
      context.handle(
        _defaultPrinterIdOverrideMeta,
        defaultPrinterIdOverride.isAcceptableOrUnknown(
          data['default_printer_id_override']!,
          _defaultPrinterIdOverrideMeta,
        ),
      );
    }
    if (data.containsKey('field_values_json')) {
      context.handle(
        _fieldValuesJsonMeta,
        fieldValuesJson.isAcceptableOrUnknown(
          data['field_values_json']!,
          _fieldValuesJsonMeta,
        ),
      );
    }
    if (data.containsKey('overrides_json')) {
      context.handle(
        _overridesJsonMeta,
        overridesJson.isAcceptableOrUnknown(
          data['overrides_json']!,
          _overridesJsonMeta,
        ),
      );
    }
    if (data.containsKey('hidden_element_ids_json')) {
      context.handle(
        _hiddenElementIdsJsonMeta,
        hiddenElementIdsJson.isAcceptableOrUnknown(
          data['hidden_element_ids_json']!,
          _hiddenElementIdsJsonMeta,
        ),
      );
    }
    if (data.containsKey('added_elements_json')) {
      context.handle(
        _addedElementsJsonMeta,
        addedElementsJson.isAcceptableOrUnknown(
          data['added_elements_json']!,
          _addedElementsJsonMeta,
        ),
      );
    }
    if (data.containsKey('element_order_override_json')) {
      context.handle(
        _elementOrderOverrideJsonMeta,
        elementOrderOverrideJson.isAcceptableOrUnknown(
          data['element_order_override_json']!,
          _elementOrderOverrideJsonMeta,
        ),
      );
    }
    if (data.containsKey('version')) {
      context.handle(
        _versionMeta,
        version.isAcceptableOrUnknown(data['version']!, _versionMeta),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    return context;
  }

  @override
  Set<i0.GeneratedColumn> get $primaryKey => {id};
  @override
  i1.ProductVariantsTableData map(
    Map<String, dynamic> data, {
    String? tablePrefix,
  }) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return i1.ProductVariantsTableData(
      id: attachedDatabase.typeMapping.read(
        i0.DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      baseTemplateId: attachedDatabase.typeMapping.read(
        i0.DriftSqlType.string,
        data['${effectivePrefix}base_template_id'],
      )!,
      sku: attachedDatabase.typeMapping.read(
        i0.DriftSqlType.string,
        data['${effectivePrefix}sku'],
      )!,
      name: attachedDatabase.typeMapping.read(
        i0.DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      defaultPrinterIdOverride: attachedDatabase.typeMapping.read(
        i0.DriftSqlType.string,
        data['${effectivePrefix}default_printer_id_override'],
      ),
      fieldValuesJson: attachedDatabase.typeMapping.read(
        i0.DriftSqlType.string,
        data['${effectivePrefix}field_values_json'],
      )!,
      overridesJson: attachedDatabase.typeMapping.read(
        i0.DriftSqlType.string,
        data['${effectivePrefix}overrides_json'],
      )!,
      hiddenElementIdsJson: attachedDatabase.typeMapping.read(
        i0.DriftSqlType.string,
        data['${effectivePrefix}hidden_element_ids_json'],
      )!,
      addedElementsJson: attachedDatabase.typeMapping.read(
        i0.DriftSqlType.string,
        data['${effectivePrefix}added_elements_json'],
      )!,
      elementOrderOverrideJson: attachedDatabase.typeMapping.read(
        i0.DriftSqlType.string,
        data['${effectivePrefix}element_order_override_json'],
      ),
      version: attachedDatabase.typeMapping.read(
        i0.DriftSqlType.int,
        data['${effectivePrefix}version'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        i0.DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        i0.DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $ProductVariantsTableTable createAlias(String alias) {
    return $ProductVariantsTableTable(attachedDatabase, alias);
  }
}

class ProductVariantsTableData extends i0.DataClass
    implements i0.Insertable<i1.ProductVariantsTableData> {
  final String id;
  final String baseTemplateId;
  final String sku;
  final String name;
  final String? defaultPrinterIdOverride;
  final String fieldValuesJson;
  final String overridesJson;
  final String hiddenElementIdsJson;
  final String addedElementsJson;
  final String? elementOrderOverrideJson;
  final int version;
  final DateTime createdAt;
  final DateTime updatedAt;
  const ProductVariantsTableData({
    required this.id,
    required this.baseTemplateId,
    required this.sku,
    required this.name,
    this.defaultPrinterIdOverride,
    required this.fieldValuesJson,
    required this.overridesJson,
    required this.hiddenElementIdsJson,
    required this.addedElementsJson,
    this.elementOrderOverrideJson,
    required this.version,
    required this.createdAt,
    required this.updatedAt,
  });
  @override
  Map<String, i0.Expression> toColumns(bool nullToAbsent) {
    final map = <String, i0.Expression>{};
    map['id'] = i0.Variable<String>(id);
    map['base_template_id'] = i0.Variable<String>(baseTemplateId);
    map['sku'] = i0.Variable<String>(sku);
    map['name'] = i0.Variable<String>(name);
    if (!nullToAbsent || defaultPrinterIdOverride != null) {
      map['default_printer_id_override'] = i0.Variable<String>(
        defaultPrinterIdOverride,
      );
    }
    map['field_values_json'] = i0.Variable<String>(fieldValuesJson);
    map['overrides_json'] = i0.Variable<String>(overridesJson);
    map['hidden_element_ids_json'] = i0.Variable<String>(hiddenElementIdsJson);
    map['added_elements_json'] = i0.Variable<String>(addedElementsJson);
    if (!nullToAbsent || elementOrderOverrideJson != null) {
      map['element_order_override_json'] = i0.Variable<String>(
        elementOrderOverrideJson,
      );
    }
    map['version'] = i0.Variable<int>(version);
    map['created_at'] = i0.Variable<DateTime>(createdAt);
    map['updated_at'] = i0.Variable<DateTime>(updatedAt);
    return map;
  }

  i1.ProductVariantsTableCompanion toCompanion(bool nullToAbsent) {
    return i1.ProductVariantsTableCompanion(
      id: i0.Value(id),
      baseTemplateId: i0.Value(baseTemplateId),
      sku: i0.Value(sku),
      name: i0.Value(name),
      defaultPrinterIdOverride: defaultPrinterIdOverride == null && nullToAbsent
          ? const i0.Value.absent()
          : i0.Value(defaultPrinterIdOverride),
      fieldValuesJson: i0.Value(fieldValuesJson),
      overridesJson: i0.Value(overridesJson),
      hiddenElementIdsJson: i0.Value(hiddenElementIdsJson),
      addedElementsJson: i0.Value(addedElementsJson),
      elementOrderOverrideJson: elementOrderOverrideJson == null && nullToAbsent
          ? const i0.Value.absent()
          : i0.Value(elementOrderOverrideJson),
      version: i0.Value(version),
      createdAt: i0.Value(createdAt),
      updatedAt: i0.Value(updatedAt),
    );
  }

  factory ProductVariantsTableData.fromJson(
    Map<String, dynamic> json, {
    i0.ValueSerializer? serializer,
  }) {
    serializer ??= i0.driftRuntimeOptions.defaultSerializer;
    return ProductVariantsTableData(
      id: serializer.fromJson<String>(json['id']),
      baseTemplateId: serializer.fromJson<String>(json['baseTemplateId']),
      sku: serializer.fromJson<String>(json['sku']),
      name: serializer.fromJson<String>(json['name']),
      defaultPrinterIdOverride: serializer.fromJson<String?>(
        json['defaultPrinterIdOverride'],
      ),
      fieldValuesJson: serializer.fromJson<String>(json['fieldValuesJson']),
      overridesJson: serializer.fromJson<String>(json['overridesJson']),
      hiddenElementIdsJson: serializer.fromJson<String>(
        json['hiddenElementIdsJson'],
      ),
      addedElementsJson: serializer.fromJson<String>(json['addedElementsJson']),
      elementOrderOverrideJson: serializer.fromJson<String?>(
        json['elementOrderOverrideJson'],
      ),
      version: serializer.fromJson<int>(json['version']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({i0.ValueSerializer? serializer}) {
    serializer ??= i0.driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'baseTemplateId': serializer.toJson<String>(baseTemplateId),
      'sku': serializer.toJson<String>(sku),
      'name': serializer.toJson<String>(name),
      'defaultPrinterIdOverride': serializer.toJson<String?>(
        defaultPrinterIdOverride,
      ),
      'fieldValuesJson': serializer.toJson<String>(fieldValuesJson),
      'overridesJson': serializer.toJson<String>(overridesJson),
      'hiddenElementIdsJson': serializer.toJson<String>(hiddenElementIdsJson),
      'addedElementsJson': serializer.toJson<String>(addedElementsJson),
      'elementOrderOverrideJson': serializer.toJson<String?>(
        elementOrderOverrideJson,
      ),
      'version': serializer.toJson<int>(version),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  i1.ProductVariantsTableData copyWith({
    String? id,
    String? baseTemplateId,
    String? sku,
    String? name,
    i0.Value<String?> defaultPrinterIdOverride = const i0.Value.absent(),
    String? fieldValuesJson,
    String? overridesJson,
    String? hiddenElementIdsJson,
    String? addedElementsJson,
    i0.Value<String?> elementOrderOverrideJson = const i0.Value.absent(),
    int? version,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) => i1.ProductVariantsTableData(
    id: id ?? this.id,
    baseTemplateId: baseTemplateId ?? this.baseTemplateId,
    sku: sku ?? this.sku,
    name: name ?? this.name,
    defaultPrinterIdOverride: defaultPrinterIdOverride.present
        ? defaultPrinterIdOverride.value
        : this.defaultPrinterIdOverride,
    fieldValuesJson: fieldValuesJson ?? this.fieldValuesJson,
    overridesJson: overridesJson ?? this.overridesJson,
    hiddenElementIdsJson: hiddenElementIdsJson ?? this.hiddenElementIdsJson,
    addedElementsJson: addedElementsJson ?? this.addedElementsJson,
    elementOrderOverrideJson: elementOrderOverrideJson.present
        ? elementOrderOverrideJson.value
        : this.elementOrderOverrideJson,
    version: version ?? this.version,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  ProductVariantsTableData copyWithCompanion(
    i1.ProductVariantsTableCompanion data,
  ) {
    return ProductVariantsTableData(
      id: data.id.present ? data.id.value : this.id,
      baseTemplateId: data.baseTemplateId.present
          ? data.baseTemplateId.value
          : this.baseTemplateId,
      sku: data.sku.present ? data.sku.value : this.sku,
      name: data.name.present ? data.name.value : this.name,
      defaultPrinterIdOverride: data.defaultPrinterIdOverride.present
          ? data.defaultPrinterIdOverride.value
          : this.defaultPrinterIdOverride,
      fieldValuesJson: data.fieldValuesJson.present
          ? data.fieldValuesJson.value
          : this.fieldValuesJson,
      overridesJson: data.overridesJson.present
          ? data.overridesJson.value
          : this.overridesJson,
      hiddenElementIdsJson: data.hiddenElementIdsJson.present
          ? data.hiddenElementIdsJson.value
          : this.hiddenElementIdsJson,
      addedElementsJson: data.addedElementsJson.present
          ? data.addedElementsJson.value
          : this.addedElementsJson,
      elementOrderOverrideJson: data.elementOrderOverrideJson.present
          ? data.elementOrderOverrideJson.value
          : this.elementOrderOverrideJson,
      version: data.version.present ? data.version.value : this.version,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ProductVariantsTableData(')
          ..write('id: $id, ')
          ..write('baseTemplateId: $baseTemplateId, ')
          ..write('sku: $sku, ')
          ..write('name: $name, ')
          ..write('defaultPrinterIdOverride: $defaultPrinterIdOverride, ')
          ..write('fieldValuesJson: $fieldValuesJson, ')
          ..write('overridesJson: $overridesJson, ')
          ..write('hiddenElementIdsJson: $hiddenElementIdsJson, ')
          ..write('addedElementsJson: $addedElementsJson, ')
          ..write('elementOrderOverrideJson: $elementOrderOverrideJson, ')
          ..write('version: $version, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    baseTemplateId,
    sku,
    name,
    defaultPrinterIdOverride,
    fieldValuesJson,
    overridesJson,
    hiddenElementIdsJson,
    addedElementsJson,
    elementOrderOverrideJson,
    version,
    createdAt,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is i1.ProductVariantsTableData &&
          other.id == this.id &&
          other.baseTemplateId == this.baseTemplateId &&
          other.sku == this.sku &&
          other.name == this.name &&
          other.defaultPrinterIdOverride == this.defaultPrinterIdOverride &&
          other.fieldValuesJson == this.fieldValuesJson &&
          other.overridesJson == this.overridesJson &&
          other.hiddenElementIdsJson == this.hiddenElementIdsJson &&
          other.addedElementsJson == this.addedElementsJson &&
          other.elementOrderOverrideJson == this.elementOrderOverrideJson &&
          other.version == this.version &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt);
}

class ProductVariantsTableCompanion
    extends i0.UpdateCompanion<i1.ProductVariantsTableData> {
  final i0.Value<String> id;
  final i0.Value<String> baseTemplateId;
  final i0.Value<String> sku;
  final i0.Value<String> name;
  final i0.Value<String?> defaultPrinterIdOverride;
  final i0.Value<String> fieldValuesJson;
  final i0.Value<String> overridesJson;
  final i0.Value<String> hiddenElementIdsJson;
  final i0.Value<String> addedElementsJson;
  final i0.Value<String?> elementOrderOverrideJson;
  final i0.Value<int> version;
  final i0.Value<DateTime> createdAt;
  final i0.Value<DateTime> updatedAt;
  final i0.Value<int> rowid;
  const ProductVariantsTableCompanion({
    this.id = const i0.Value.absent(),
    this.baseTemplateId = const i0.Value.absent(),
    this.sku = const i0.Value.absent(),
    this.name = const i0.Value.absent(),
    this.defaultPrinterIdOverride = const i0.Value.absent(),
    this.fieldValuesJson = const i0.Value.absent(),
    this.overridesJson = const i0.Value.absent(),
    this.hiddenElementIdsJson = const i0.Value.absent(),
    this.addedElementsJson = const i0.Value.absent(),
    this.elementOrderOverrideJson = const i0.Value.absent(),
    this.version = const i0.Value.absent(),
    this.createdAt = const i0.Value.absent(),
    this.updatedAt = const i0.Value.absent(),
    this.rowid = const i0.Value.absent(),
  });
  ProductVariantsTableCompanion.insert({
    required String id,
    required String baseTemplateId,
    required String sku,
    required String name,
    this.defaultPrinterIdOverride = const i0.Value.absent(),
    this.fieldValuesJson = const i0.Value.absent(),
    this.overridesJson = const i0.Value.absent(),
    this.hiddenElementIdsJson = const i0.Value.absent(),
    this.addedElementsJson = const i0.Value.absent(),
    this.elementOrderOverrideJson = const i0.Value.absent(),
    this.version = const i0.Value.absent(),
    required DateTime createdAt,
    required DateTime updatedAt,
    this.rowid = const i0.Value.absent(),
  }) : id = i0.Value(id),
       baseTemplateId = i0.Value(baseTemplateId),
       sku = i0.Value(sku),
       name = i0.Value(name),
       createdAt = i0.Value(createdAt),
       updatedAt = i0.Value(updatedAt);
  static i0.Insertable<i1.ProductVariantsTableData> custom({
    i0.Expression<String>? id,
    i0.Expression<String>? baseTemplateId,
    i0.Expression<String>? sku,
    i0.Expression<String>? name,
    i0.Expression<String>? defaultPrinterIdOverride,
    i0.Expression<String>? fieldValuesJson,
    i0.Expression<String>? overridesJson,
    i0.Expression<String>? hiddenElementIdsJson,
    i0.Expression<String>? addedElementsJson,
    i0.Expression<String>? elementOrderOverrideJson,
    i0.Expression<int>? version,
    i0.Expression<DateTime>? createdAt,
    i0.Expression<DateTime>? updatedAt,
    i0.Expression<int>? rowid,
  }) {
    return i0.RawValuesInsertable({
      if (id != null) 'id': id,
      if (baseTemplateId != null) 'base_template_id': baseTemplateId,
      if (sku != null) 'sku': sku,
      if (name != null) 'name': name,
      if (defaultPrinterIdOverride != null)
        'default_printer_id_override': defaultPrinterIdOverride,
      if (fieldValuesJson != null) 'field_values_json': fieldValuesJson,
      if (overridesJson != null) 'overrides_json': overridesJson,
      if (hiddenElementIdsJson != null)
        'hidden_element_ids_json': hiddenElementIdsJson,
      if (addedElementsJson != null) 'added_elements_json': addedElementsJson,
      if (elementOrderOverrideJson != null)
        'element_order_override_json': elementOrderOverrideJson,
      if (version != null) 'version': version,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  i1.ProductVariantsTableCompanion copyWith({
    i0.Value<String>? id,
    i0.Value<String>? baseTemplateId,
    i0.Value<String>? sku,
    i0.Value<String>? name,
    i0.Value<String?>? defaultPrinterIdOverride,
    i0.Value<String>? fieldValuesJson,
    i0.Value<String>? overridesJson,
    i0.Value<String>? hiddenElementIdsJson,
    i0.Value<String>? addedElementsJson,
    i0.Value<String?>? elementOrderOverrideJson,
    i0.Value<int>? version,
    i0.Value<DateTime>? createdAt,
    i0.Value<DateTime>? updatedAt,
    i0.Value<int>? rowid,
  }) {
    return i1.ProductVariantsTableCompanion(
      id: id ?? this.id,
      baseTemplateId: baseTemplateId ?? this.baseTemplateId,
      sku: sku ?? this.sku,
      name: name ?? this.name,
      defaultPrinterIdOverride:
          defaultPrinterIdOverride ?? this.defaultPrinterIdOverride,
      fieldValuesJson: fieldValuesJson ?? this.fieldValuesJson,
      overridesJson: overridesJson ?? this.overridesJson,
      hiddenElementIdsJson: hiddenElementIdsJson ?? this.hiddenElementIdsJson,
      addedElementsJson: addedElementsJson ?? this.addedElementsJson,
      elementOrderOverrideJson:
          elementOrderOverrideJson ?? this.elementOrderOverrideJson,
      version: version ?? this.version,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, i0.Expression> toColumns(bool nullToAbsent) {
    final map = <String, i0.Expression>{};
    if (id.present) {
      map['id'] = i0.Variable<String>(id.value);
    }
    if (baseTemplateId.present) {
      map['base_template_id'] = i0.Variable<String>(baseTemplateId.value);
    }
    if (sku.present) {
      map['sku'] = i0.Variable<String>(sku.value);
    }
    if (name.present) {
      map['name'] = i0.Variable<String>(name.value);
    }
    if (defaultPrinterIdOverride.present) {
      map['default_printer_id_override'] = i0.Variable<String>(
        defaultPrinterIdOverride.value,
      );
    }
    if (fieldValuesJson.present) {
      map['field_values_json'] = i0.Variable<String>(fieldValuesJson.value);
    }
    if (overridesJson.present) {
      map['overrides_json'] = i0.Variable<String>(overridesJson.value);
    }
    if (hiddenElementIdsJson.present) {
      map['hidden_element_ids_json'] = i0.Variable<String>(
        hiddenElementIdsJson.value,
      );
    }
    if (addedElementsJson.present) {
      map['added_elements_json'] = i0.Variable<String>(addedElementsJson.value);
    }
    if (elementOrderOverrideJson.present) {
      map['element_order_override_json'] = i0.Variable<String>(
        elementOrderOverrideJson.value,
      );
    }
    if (version.present) {
      map['version'] = i0.Variable<int>(version.value);
    }
    if (createdAt.present) {
      map['created_at'] = i0.Variable<DateTime>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = i0.Variable<DateTime>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = i0.Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ProductVariantsTableCompanion(')
          ..write('id: $id, ')
          ..write('baseTemplateId: $baseTemplateId, ')
          ..write('sku: $sku, ')
          ..write('name: $name, ')
          ..write('defaultPrinterIdOverride: $defaultPrinterIdOverride, ')
          ..write('fieldValuesJson: $fieldValuesJson, ')
          ..write('overridesJson: $overridesJson, ')
          ..write('hiddenElementIdsJson: $hiddenElementIdsJson, ')
          ..write('addedElementsJson: $addedElementsJson, ')
          ..write('elementOrderOverrideJson: $elementOrderOverrideJson, ')
          ..write('version: $version, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $PrintJobsTableTable extends i2.PrintJobsTable
    with i0.TableInfo<$PrintJobsTableTable, i1.PrintJobsTableData> {
  @override
  final i0.GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PrintJobsTableTable(this.attachedDatabase, [this._alias]);
  static const i0.VerificationMeta _idMeta = const i0.VerificationMeta('id');
  @override
  late final i0.GeneratedColumn<String> id = i0.GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: i0.DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const i0.VerificationMeta _baseTemplateIdMeta =
      const i0.VerificationMeta('baseTemplateId');
  @override
  late final i0.GeneratedColumn<String> baseTemplateId =
      i0.GeneratedColumn<String>(
        'base_template_id',
        aliasedName,
        false,
        type: i0.DriftSqlType.string,
        requiredDuringInsert: true,
      );
  static const i0.VerificationMeta _variantIdMeta = const i0.VerificationMeta(
    'variantId',
  );
  @override
  late final i0.GeneratedColumn<String> variantId = i0.GeneratedColumn<String>(
    'variant_id',
    aliasedName,
    true,
    type: i0.DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const i0.VerificationMeta _printerIdMeta = const i0.VerificationMeta(
    'printerId',
  );
  @override
  late final i0.GeneratedColumn<String> printerId = i0.GeneratedColumn<String>(
    'printer_id',
    aliasedName,
    false,
    type: i0.DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const i0.VerificationMeta _printerNameSnapshotMeta =
      const i0.VerificationMeta('printerNameSnapshot');
  @override
  late final i0.GeneratedColumn<String> printerNameSnapshot =
      i0.GeneratedColumn<String>(
        'printer_name_snapshot',
        aliasedName,
        false,
        type: i0.DriftSqlType.string,
        requiredDuringInsert: true,
      );
  static const i0.VerificationMeta _protocolUsedMeta =
      const i0.VerificationMeta('protocolUsed');
  @override
  late final i0.GeneratedColumn<String> protocolUsed =
      i0.GeneratedColumn<String>(
        'protocol_used',
        aliasedName,
        false,
        type: i0.DriftSqlType.string,
        requiredDuringInsert: true,
      );
  static const i0.VerificationMeta _copiesMeta = const i0.VerificationMeta(
    'copies',
  );
  @override
  late final i0.GeneratedColumn<int> copies = i0.GeneratedColumn<int>(
    'copies',
    aliasedName,
    false,
    type: i0.DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const i3.Constant(1),
  );
  static const i0.VerificationMeta _statusMeta = const i0.VerificationMeta(
    'status',
  );
  @override
  late final i0.GeneratedColumn<String> status = i0.GeneratedColumn<String>(
    'status',
    aliasedName,
    false,
    type: i0.DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const i0.VerificationMeta _errorMessageMeta =
      const i0.VerificationMeta('errorMessage');
  @override
  late final i0.GeneratedColumn<String> errorMessage =
      i0.GeneratedColumn<String>(
        'error_message',
        aliasedName,
        true,
        type: i0.DriftSqlType.string,
        requiredDuringInsert: false,
      );
  static const i0.VerificationMeta _resolvedDataSnapshotJsonMeta =
      const i0.VerificationMeta('resolvedDataSnapshotJson');
  @override
  late final i0.GeneratedColumn<String> resolvedDataSnapshotJson =
      i0.GeneratedColumn<String>(
        'resolved_data_snapshot_json',
        aliasedName,
        false,
        type: i0.DriftSqlType.string,
        requiredDuringInsert: false,
        defaultValue: const i3.Constant('{}'),
      );
  static const i0.VerificationMeta _counterRangeUsedMeta =
      const i0.VerificationMeta('counterRangeUsed');
  @override
  late final i0.GeneratedColumn<String> counterRangeUsed =
      i0.GeneratedColumn<String>(
        'counter_range_used',
        aliasedName,
        true,
        type: i0.DriftSqlType.string,
        requiredDuringInsert: false,
      );
  static const i0.VerificationMeta _createdAtMeta = const i0.VerificationMeta(
    'createdAt',
  );
  @override
  late final i0.GeneratedColumn<DateTime> createdAt =
      i0.GeneratedColumn<DateTime>(
        'created_at',
        aliasedName,
        false,
        type: i0.DriftSqlType.dateTime,
        requiredDuringInsert: true,
      );
  static const i0.VerificationMeta _completedAtMeta = const i0.VerificationMeta(
    'completedAt',
  );
  @override
  late final i0.GeneratedColumn<DateTime> completedAt =
      i0.GeneratedColumn<DateTime>(
        'completed_at',
        aliasedName,
        true,
        type: i0.DriftSqlType.dateTime,
        requiredDuringInsert: false,
      );
  @override
  List<i0.GeneratedColumn> get $columns => [
    id,
    baseTemplateId,
    variantId,
    printerId,
    printerNameSnapshot,
    protocolUsed,
    copies,
    status,
    errorMessage,
    resolvedDataSnapshotJson,
    counterRangeUsed,
    createdAt,
    completedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'print_jobs';
  @override
  i0.VerificationContext validateIntegrity(
    i0.Insertable<i1.PrintJobsTableData> instance, {
    bool isInserting = false,
  }) {
    final context = i0.VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('base_template_id')) {
      context.handle(
        _baseTemplateIdMeta,
        baseTemplateId.isAcceptableOrUnknown(
          data['base_template_id']!,
          _baseTemplateIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_baseTemplateIdMeta);
    }
    if (data.containsKey('variant_id')) {
      context.handle(
        _variantIdMeta,
        variantId.isAcceptableOrUnknown(data['variant_id']!, _variantIdMeta),
      );
    }
    if (data.containsKey('printer_id')) {
      context.handle(
        _printerIdMeta,
        printerId.isAcceptableOrUnknown(data['printer_id']!, _printerIdMeta),
      );
    } else if (isInserting) {
      context.missing(_printerIdMeta);
    }
    if (data.containsKey('printer_name_snapshot')) {
      context.handle(
        _printerNameSnapshotMeta,
        printerNameSnapshot.isAcceptableOrUnknown(
          data['printer_name_snapshot']!,
          _printerNameSnapshotMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_printerNameSnapshotMeta);
    }
    if (data.containsKey('protocol_used')) {
      context.handle(
        _protocolUsedMeta,
        protocolUsed.isAcceptableOrUnknown(
          data['protocol_used']!,
          _protocolUsedMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_protocolUsedMeta);
    }
    if (data.containsKey('copies')) {
      context.handle(
        _copiesMeta,
        copies.isAcceptableOrUnknown(data['copies']!, _copiesMeta),
      );
    }
    if (data.containsKey('status')) {
      context.handle(
        _statusMeta,
        status.isAcceptableOrUnknown(data['status']!, _statusMeta),
      );
    } else if (isInserting) {
      context.missing(_statusMeta);
    }
    if (data.containsKey('error_message')) {
      context.handle(
        _errorMessageMeta,
        errorMessage.isAcceptableOrUnknown(
          data['error_message']!,
          _errorMessageMeta,
        ),
      );
    }
    if (data.containsKey('resolved_data_snapshot_json')) {
      context.handle(
        _resolvedDataSnapshotJsonMeta,
        resolvedDataSnapshotJson.isAcceptableOrUnknown(
          data['resolved_data_snapshot_json']!,
          _resolvedDataSnapshotJsonMeta,
        ),
      );
    }
    if (data.containsKey('counter_range_used')) {
      context.handle(
        _counterRangeUsedMeta,
        counterRangeUsed.isAcceptableOrUnknown(
          data['counter_range_used']!,
          _counterRangeUsedMeta,
        ),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('completed_at')) {
      context.handle(
        _completedAtMeta,
        completedAt.isAcceptableOrUnknown(
          data['completed_at']!,
          _completedAtMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<i0.GeneratedColumn> get $primaryKey => {id};
  @override
  i1.PrintJobsTableData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return i1.PrintJobsTableData(
      id: attachedDatabase.typeMapping.read(
        i0.DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      baseTemplateId: attachedDatabase.typeMapping.read(
        i0.DriftSqlType.string,
        data['${effectivePrefix}base_template_id'],
      )!,
      variantId: attachedDatabase.typeMapping.read(
        i0.DriftSqlType.string,
        data['${effectivePrefix}variant_id'],
      ),
      printerId: attachedDatabase.typeMapping.read(
        i0.DriftSqlType.string,
        data['${effectivePrefix}printer_id'],
      )!,
      printerNameSnapshot: attachedDatabase.typeMapping.read(
        i0.DriftSqlType.string,
        data['${effectivePrefix}printer_name_snapshot'],
      )!,
      protocolUsed: attachedDatabase.typeMapping.read(
        i0.DriftSqlType.string,
        data['${effectivePrefix}protocol_used'],
      )!,
      copies: attachedDatabase.typeMapping.read(
        i0.DriftSqlType.int,
        data['${effectivePrefix}copies'],
      )!,
      status: attachedDatabase.typeMapping.read(
        i0.DriftSqlType.string,
        data['${effectivePrefix}status'],
      )!,
      errorMessage: attachedDatabase.typeMapping.read(
        i0.DriftSqlType.string,
        data['${effectivePrefix}error_message'],
      ),
      resolvedDataSnapshotJson: attachedDatabase.typeMapping.read(
        i0.DriftSqlType.string,
        data['${effectivePrefix}resolved_data_snapshot_json'],
      )!,
      counterRangeUsed: attachedDatabase.typeMapping.read(
        i0.DriftSqlType.string,
        data['${effectivePrefix}counter_range_used'],
      ),
      createdAt: attachedDatabase.typeMapping.read(
        i0.DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
      completedAt: attachedDatabase.typeMapping.read(
        i0.DriftSqlType.dateTime,
        data['${effectivePrefix}completed_at'],
      ),
    );
  }

  @override
  $PrintJobsTableTable createAlias(String alias) {
    return $PrintJobsTableTable(attachedDatabase, alias);
  }
}

class PrintJobsTableData extends i0.DataClass
    implements i0.Insertable<i1.PrintJobsTableData> {
  final String id;
  final String baseTemplateId;
  final String? variantId;
  final String printerId;
  final String printerNameSnapshot;
  final String protocolUsed;
  final int copies;
  final String status;
  final String? errorMessage;
  final String resolvedDataSnapshotJson;
  final String? counterRangeUsed;
  final DateTime createdAt;
  final DateTime? completedAt;
  const PrintJobsTableData({
    required this.id,
    required this.baseTemplateId,
    this.variantId,
    required this.printerId,
    required this.printerNameSnapshot,
    required this.protocolUsed,
    required this.copies,
    required this.status,
    this.errorMessage,
    required this.resolvedDataSnapshotJson,
    this.counterRangeUsed,
    required this.createdAt,
    this.completedAt,
  });
  @override
  Map<String, i0.Expression> toColumns(bool nullToAbsent) {
    final map = <String, i0.Expression>{};
    map['id'] = i0.Variable<String>(id);
    map['base_template_id'] = i0.Variable<String>(baseTemplateId);
    if (!nullToAbsent || variantId != null) {
      map['variant_id'] = i0.Variable<String>(variantId);
    }
    map['printer_id'] = i0.Variable<String>(printerId);
    map['printer_name_snapshot'] = i0.Variable<String>(printerNameSnapshot);
    map['protocol_used'] = i0.Variable<String>(protocolUsed);
    map['copies'] = i0.Variable<int>(copies);
    map['status'] = i0.Variable<String>(status);
    if (!nullToAbsent || errorMessage != null) {
      map['error_message'] = i0.Variable<String>(errorMessage);
    }
    map['resolved_data_snapshot_json'] = i0.Variable<String>(
      resolvedDataSnapshotJson,
    );
    if (!nullToAbsent || counterRangeUsed != null) {
      map['counter_range_used'] = i0.Variable<String>(counterRangeUsed);
    }
    map['created_at'] = i0.Variable<DateTime>(createdAt);
    if (!nullToAbsent || completedAt != null) {
      map['completed_at'] = i0.Variable<DateTime>(completedAt);
    }
    return map;
  }

  i1.PrintJobsTableCompanion toCompanion(bool nullToAbsent) {
    return i1.PrintJobsTableCompanion(
      id: i0.Value(id),
      baseTemplateId: i0.Value(baseTemplateId),
      variantId: variantId == null && nullToAbsent
          ? const i0.Value.absent()
          : i0.Value(variantId),
      printerId: i0.Value(printerId),
      printerNameSnapshot: i0.Value(printerNameSnapshot),
      protocolUsed: i0.Value(protocolUsed),
      copies: i0.Value(copies),
      status: i0.Value(status),
      errorMessage: errorMessage == null && nullToAbsent
          ? const i0.Value.absent()
          : i0.Value(errorMessage),
      resolvedDataSnapshotJson: i0.Value(resolvedDataSnapshotJson),
      counterRangeUsed: counterRangeUsed == null && nullToAbsent
          ? const i0.Value.absent()
          : i0.Value(counterRangeUsed),
      createdAt: i0.Value(createdAt),
      completedAt: completedAt == null && nullToAbsent
          ? const i0.Value.absent()
          : i0.Value(completedAt),
    );
  }

  factory PrintJobsTableData.fromJson(
    Map<String, dynamic> json, {
    i0.ValueSerializer? serializer,
  }) {
    serializer ??= i0.driftRuntimeOptions.defaultSerializer;
    return PrintJobsTableData(
      id: serializer.fromJson<String>(json['id']),
      baseTemplateId: serializer.fromJson<String>(json['baseTemplateId']),
      variantId: serializer.fromJson<String?>(json['variantId']),
      printerId: serializer.fromJson<String>(json['printerId']),
      printerNameSnapshot: serializer.fromJson<String>(
        json['printerNameSnapshot'],
      ),
      protocolUsed: serializer.fromJson<String>(json['protocolUsed']),
      copies: serializer.fromJson<int>(json['copies']),
      status: serializer.fromJson<String>(json['status']),
      errorMessage: serializer.fromJson<String?>(json['errorMessage']),
      resolvedDataSnapshotJson: serializer.fromJson<String>(
        json['resolvedDataSnapshotJson'],
      ),
      counterRangeUsed: serializer.fromJson<String?>(json['counterRangeUsed']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      completedAt: serializer.fromJson<DateTime?>(json['completedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({i0.ValueSerializer? serializer}) {
    serializer ??= i0.driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'baseTemplateId': serializer.toJson<String>(baseTemplateId),
      'variantId': serializer.toJson<String?>(variantId),
      'printerId': serializer.toJson<String>(printerId),
      'printerNameSnapshot': serializer.toJson<String>(printerNameSnapshot),
      'protocolUsed': serializer.toJson<String>(protocolUsed),
      'copies': serializer.toJson<int>(copies),
      'status': serializer.toJson<String>(status),
      'errorMessage': serializer.toJson<String?>(errorMessage),
      'resolvedDataSnapshotJson': serializer.toJson<String>(
        resolvedDataSnapshotJson,
      ),
      'counterRangeUsed': serializer.toJson<String?>(counterRangeUsed),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'completedAt': serializer.toJson<DateTime?>(completedAt),
    };
  }

  i1.PrintJobsTableData copyWith({
    String? id,
    String? baseTemplateId,
    i0.Value<String?> variantId = const i0.Value.absent(),
    String? printerId,
    String? printerNameSnapshot,
    String? protocolUsed,
    int? copies,
    String? status,
    i0.Value<String?> errorMessage = const i0.Value.absent(),
    String? resolvedDataSnapshotJson,
    i0.Value<String?> counterRangeUsed = const i0.Value.absent(),
    DateTime? createdAt,
    i0.Value<DateTime?> completedAt = const i0.Value.absent(),
  }) => i1.PrintJobsTableData(
    id: id ?? this.id,
    baseTemplateId: baseTemplateId ?? this.baseTemplateId,
    variantId: variantId.present ? variantId.value : this.variantId,
    printerId: printerId ?? this.printerId,
    printerNameSnapshot: printerNameSnapshot ?? this.printerNameSnapshot,
    protocolUsed: protocolUsed ?? this.protocolUsed,
    copies: copies ?? this.copies,
    status: status ?? this.status,
    errorMessage: errorMessage.present ? errorMessage.value : this.errorMessage,
    resolvedDataSnapshotJson:
        resolvedDataSnapshotJson ?? this.resolvedDataSnapshotJson,
    counterRangeUsed: counterRangeUsed.present
        ? counterRangeUsed.value
        : this.counterRangeUsed,
    createdAt: createdAt ?? this.createdAt,
    completedAt: completedAt.present ? completedAt.value : this.completedAt,
  );
  PrintJobsTableData copyWithCompanion(i1.PrintJobsTableCompanion data) {
    return PrintJobsTableData(
      id: data.id.present ? data.id.value : this.id,
      baseTemplateId: data.baseTemplateId.present
          ? data.baseTemplateId.value
          : this.baseTemplateId,
      variantId: data.variantId.present ? data.variantId.value : this.variantId,
      printerId: data.printerId.present ? data.printerId.value : this.printerId,
      printerNameSnapshot: data.printerNameSnapshot.present
          ? data.printerNameSnapshot.value
          : this.printerNameSnapshot,
      protocolUsed: data.protocolUsed.present
          ? data.protocolUsed.value
          : this.protocolUsed,
      copies: data.copies.present ? data.copies.value : this.copies,
      status: data.status.present ? data.status.value : this.status,
      errorMessage: data.errorMessage.present
          ? data.errorMessage.value
          : this.errorMessage,
      resolvedDataSnapshotJson: data.resolvedDataSnapshotJson.present
          ? data.resolvedDataSnapshotJson.value
          : this.resolvedDataSnapshotJson,
      counterRangeUsed: data.counterRangeUsed.present
          ? data.counterRangeUsed.value
          : this.counterRangeUsed,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      completedAt: data.completedAt.present
          ? data.completedAt.value
          : this.completedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('PrintJobsTableData(')
          ..write('id: $id, ')
          ..write('baseTemplateId: $baseTemplateId, ')
          ..write('variantId: $variantId, ')
          ..write('printerId: $printerId, ')
          ..write('printerNameSnapshot: $printerNameSnapshot, ')
          ..write('protocolUsed: $protocolUsed, ')
          ..write('copies: $copies, ')
          ..write('status: $status, ')
          ..write('errorMessage: $errorMessage, ')
          ..write('resolvedDataSnapshotJson: $resolvedDataSnapshotJson, ')
          ..write('counterRangeUsed: $counterRangeUsed, ')
          ..write('createdAt: $createdAt, ')
          ..write('completedAt: $completedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    baseTemplateId,
    variantId,
    printerId,
    printerNameSnapshot,
    protocolUsed,
    copies,
    status,
    errorMessage,
    resolvedDataSnapshotJson,
    counterRangeUsed,
    createdAt,
    completedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is i1.PrintJobsTableData &&
          other.id == this.id &&
          other.baseTemplateId == this.baseTemplateId &&
          other.variantId == this.variantId &&
          other.printerId == this.printerId &&
          other.printerNameSnapshot == this.printerNameSnapshot &&
          other.protocolUsed == this.protocolUsed &&
          other.copies == this.copies &&
          other.status == this.status &&
          other.errorMessage == this.errorMessage &&
          other.resolvedDataSnapshotJson == this.resolvedDataSnapshotJson &&
          other.counterRangeUsed == this.counterRangeUsed &&
          other.createdAt == this.createdAt &&
          other.completedAt == this.completedAt);
}

class PrintJobsTableCompanion
    extends i0.UpdateCompanion<i1.PrintJobsTableData> {
  final i0.Value<String> id;
  final i0.Value<String> baseTemplateId;
  final i0.Value<String?> variantId;
  final i0.Value<String> printerId;
  final i0.Value<String> printerNameSnapshot;
  final i0.Value<String> protocolUsed;
  final i0.Value<int> copies;
  final i0.Value<String> status;
  final i0.Value<String?> errorMessage;
  final i0.Value<String> resolvedDataSnapshotJson;
  final i0.Value<String?> counterRangeUsed;
  final i0.Value<DateTime> createdAt;
  final i0.Value<DateTime?> completedAt;
  final i0.Value<int> rowid;
  const PrintJobsTableCompanion({
    this.id = const i0.Value.absent(),
    this.baseTemplateId = const i0.Value.absent(),
    this.variantId = const i0.Value.absent(),
    this.printerId = const i0.Value.absent(),
    this.printerNameSnapshot = const i0.Value.absent(),
    this.protocolUsed = const i0.Value.absent(),
    this.copies = const i0.Value.absent(),
    this.status = const i0.Value.absent(),
    this.errorMessage = const i0.Value.absent(),
    this.resolvedDataSnapshotJson = const i0.Value.absent(),
    this.counterRangeUsed = const i0.Value.absent(),
    this.createdAt = const i0.Value.absent(),
    this.completedAt = const i0.Value.absent(),
    this.rowid = const i0.Value.absent(),
  });
  PrintJobsTableCompanion.insert({
    required String id,
    required String baseTemplateId,
    this.variantId = const i0.Value.absent(),
    required String printerId,
    required String printerNameSnapshot,
    required String protocolUsed,
    this.copies = const i0.Value.absent(),
    required String status,
    this.errorMessage = const i0.Value.absent(),
    this.resolvedDataSnapshotJson = const i0.Value.absent(),
    this.counterRangeUsed = const i0.Value.absent(),
    required DateTime createdAt,
    this.completedAt = const i0.Value.absent(),
    this.rowid = const i0.Value.absent(),
  }) : id = i0.Value(id),
       baseTemplateId = i0.Value(baseTemplateId),
       printerId = i0.Value(printerId),
       printerNameSnapshot = i0.Value(printerNameSnapshot),
       protocolUsed = i0.Value(protocolUsed),
       status = i0.Value(status),
       createdAt = i0.Value(createdAt);
  static i0.Insertable<i1.PrintJobsTableData> custom({
    i0.Expression<String>? id,
    i0.Expression<String>? baseTemplateId,
    i0.Expression<String>? variantId,
    i0.Expression<String>? printerId,
    i0.Expression<String>? printerNameSnapshot,
    i0.Expression<String>? protocolUsed,
    i0.Expression<int>? copies,
    i0.Expression<String>? status,
    i0.Expression<String>? errorMessage,
    i0.Expression<String>? resolvedDataSnapshotJson,
    i0.Expression<String>? counterRangeUsed,
    i0.Expression<DateTime>? createdAt,
    i0.Expression<DateTime>? completedAt,
    i0.Expression<int>? rowid,
  }) {
    return i0.RawValuesInsertable({
      if (id != null) 'id': id,
      if (baseTemplateId != null) 'base_template_id': baseTemplateId,
      if (variantId != null) 'variant_id': variantId,
      if (printerId != null) 'printer_id': printerId,
      if (printerNameSnapshot != null)
        'printer_name_snapshot': printerNameSnapshot,
      if (protocolUsed != null) 'protocol_used': protocolUsed,
      if (copies != null) 'copies': copies,
      if (status != null) 'status': status,
      if (errorMessage != null) 'error_message': errorMessage,
      if (resolvedDataSnapshotJson != null)
        'resolved_data_snapshot_json': resolvedDataSnapshotJson,
      if (counterRangeUsed != null) 'counter_range_used': counterRangeUsed,
      if (createdAt != null) 'created_at': createdAt,
      if (completedAt != null) 'completed_at': completedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  i1.PrintJobsTableCompanion copyWith({
    i0.Value<String>? id,
    i0.Value<String>? baseTemplateId,
    i0.Value<String?>? variantId,
    i0.Value<String>? printerId,
    i0.Value<String>? printerNameSnapshot,
    i0.Value<String>? protocolUsed,
    i0.Value<int>? copies,
    i0.Value<String>? status,
    i0.Value<String?>? errorMessage,
    i0.Value<String>? resolvedDataSnapshotJson,
    i0.Value<String?>? counterRangeUsed,
    i0.Value<DateTime>? createdAt,
    i0.Value<DateTime?>? completedAt,
    i0.Value<int>? rowid,
  }) {
    return i1.PrintJobsTableCompanion(
      id: id ?? this.id,
      baseTemplateId: baseTemplateId ?? this.baseTemplateId,
      variantId: variantId ?? this.variantId,
      printerId: printerId ?? this.printerId,
      printerNameSnapshot: printerNameSnapshot ?? this.printerNameSnapshot,
      protocolUsed: protocolUsed ?? this.protocolUsed,
      copies: copies ?? this.copies,
      status: status ?? this.status,
      errorMessage: errorMessage ?? this.errorMessage,
      resolvedDataSnapshotJson:
          resolvedDataSnapshotJson ?? this.resolvedDataSnapshotJson,
      counterRangeUsed: counterRangeUsed ?? this.counterRangeUsed,
      createdAt: createdAt ?? this.createdAt,
      completedAt: completedAt ?? this.completedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, i0.Expression> toColumns(bool nullToAbsent) {
    final map = <String, i0.Expression>{};
    if (id.present) {
      map['id'] = i0.Variable<String>(id.value);
    }
    if (baseTemplateId.present) {
      map['base_template_id'] = i0.Variable<String>(baseTemplateId.value);
    }
    if (variantId.present) {
      map['variant_id'] = i0.Variable<String>(variantId.value);
    }
    if (printerId.present) {
      map['printer_id'] = i0.Variable<String>(printerId.value);
    }
    if (printerNameSnapshot.present) {
      map['printer_name_snapshot'] = i0.Variable<String>(
        printerNameSnapshot.value,
      );
    }
    if (protocolUsed.present) {
      map['protocol_used'] = i0.Variable<String>(protocolUsed.value);
    }
    if (copies.present) {
      map['copies'] = i0.Variable<int>(copies.value);
    }
    if (status.present) {
      map['status'] = i0.Variable<String>(status.value);
    }
    if (errorMessage.present) {
      map['error_message'] = i0.Variable<String>(errorMessage.value);
    }
    if (resolvedDataSnapshotJson.present) {
      map['resolved_data_snapshot_json'] = i0.Variable<String>(
        resolvedDataSnapshotJson.value,
      );
    }
    if (counterRangeUsed.present) {
      map['counter_range_used'] = i0.Variable<String>(counterRangeUsed.value);
    }
    if (createdAt.present) {
      map['created_at'] = i0.Variable<DateTime>(createdAt.value);
    }
    if (completedAt.present) {
      map['completed_at'] = i0.Variable<DateTime>(completedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = i0.Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PrintJobsTableCompanion(')
          ..write('id: $id, ')
          ..write('baseTemplateId: $baseTemplateId, ')
          ..write('variantId: $variantId, ')
          ..write('printerId: $printerId, ')
          ..write('printerNameSnapshot: $printerNameSnapshot, ')
          ..write('protocolUsed: $protocolUsed, ')
          ..write('copies: $copies, ')
          ..write('status: $status, ')
          ..write('errorMessage: $errorMessage, ')
          ..write('resolvedDataSnapshotJson: $resolvedDataSnapshotJson, ')
          ..write('counterRangeUsed: $counterRangeUsed, ')
          ..write('createdAt: $createdAt, ')
          ..write('completedAt: $completedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $SerialCountersTableTable extends i2.SerialCountersTable
    with i0.TableInfo<$SerialCountersTableTable, i1.SerialCountersTableData> {
  @override
  final i0.GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SerialCountersTableTable(this.attachedDatabase, [this._alias]);
  static const i0.VerificationMeta _idMeta = const i0.VerificationMeta('id');
  @override
  late final i0.GeneratedColumn<String> id = i0.GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: i0.DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const i0.VerificationMeta _keyMeta = const i0.VerificationMeta('key');
  @override
  late final i0.GeneratedColumn<String> key = i0.GeneratedColumn<String>(
    'key',
    aliasedName,
    false,
    type: i0.DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const i0.VerificationMeta _scopeMeta = const i0.VerificationMeta(
    'scope',
  );
  @override
  late final i0.GeneratedColumn<String> scope = i0.GeneratedColumn<String>(
    'scope',
    aliasedName,
    false,
    type: i0.DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const i0.VerificationMeta _scopeRefIdMeta = const i0.VerificationMeta(
    'scopeRefId',
  );
  @override
  late final i0.GeneratedColumn<String> scopeRefId = i0.GeneratedColumn<String>(
    'scope_ref_id',
    aliasedName,
    true,
    type: i0.DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const i0.VerificationMeta _currentValueMeta =
      const i0.VerificationMeta('currentValue');
  @override
  late final i0.GeneratedColumn<int> currentValue = i0.GeneratedColumn<int>(
    'current_value',
    aliasedName,
    false,
    type: i0.DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const i3.Constant(0),
  );
  static const i0.VerificationMeta _stepMeta = const i0.VerificationMeta(
    'step',
  );
  @override
  late final i0.GeneratedColumn<int> step = i0.GeneratedColumn<int>(
    'step',
    aliasedName,
    false,
    type: i0.DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const i3.Constant(1),
  );
  static const i0.VerificationMeta _padWidthMeta = const i0.VerificationMeta(
    'padWidth',
  );
  @override
  late final i0.GeneratedColumn<int> padWidth = i0.GeneratedColumn<int>(
    'pad_width',
    aliasedName,
    false,
    type: i0.DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const i3.Constant(5),
  );
  static const i0.VerificationMeta _prefixMeta = const i0.VerificationMeta(
    'prefix',
  );
  @override
  late final i0.GeneratedColumn<String> prefix = i0.GeneratedColumn<String>(
    'prefix',
    aliasedName,
    false,
    type: i0.DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const i3.Constant(''),
  );
  static const i0.VerificationMeta _suffixMeta = const i0.VerificationMeta(
    'suffix',
  );
  @override
  late final i0.GeneratedColumn<String> suffix = i0.GeneratedColumn<String>(
    'suffix',
    aliasedName,
    false,
    type: i0.DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const i3.Constant(''),
  );
  static const i0.VerificationMeta _updatedAtMeta = const i0.VerificationMeta(
    'updatedAt',
  );
  @override
  late final i0.GeneratedColumn<DateTime> updatedAt =
      i0.GeneratedColumn<DateTime>(
        'updated_at',
        aliasedName,
        false,
        type: i0.DriftSqlType.dateTime,
        requiredDuringInsert: true,
      );
  @override
  List<i0.GeneratedColumn> get $columns => [
    id,
    key,
    scope,
    scopeRefId,
    currentValue,
    step,
    padWidth,
    prefix,
    suffix,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'serial_counters';
  @override
  i0.VerificationContext validateIntegrity(
    i0.Insertable<i1.SerialCountersTableData> instance, {
    bool isInserting = false,
  }) {
    final context = i0.VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('key')) {
      context.handle(
        _keyMeta,
        key.isAcceptableOrUnknown(data['key']!, _keyMeta),
      );
    } else if (isInserting) {
      context.missing(_keyMeta);
    }
    if (data.containsKey('scope')) {
      context.handle(
        _scopeMeta,
        scope.isAcceptableOrUnknown(data['scope']!, _scopeMeta),
      );
    } else if (isInserting) {
      context.missing(_scopeMeta);
    }
    if (data.containsKey('scope_ref_id')) {
      context.handle(
        _scopeRefIdMeta,
        scopeRefId.isAcceptableOrUnknown(
          data['scope_ref_id']!,
          _scopeRefIdMeta,
        ),
      );
    }
    if (data.containsKey('current_value')) {
      context.handle(
        _currentValueMeta,
        currentValue.isAcceptableOrUnknown(
          data['current_value']!,
          _currentValueMeta,
        ),
      );
    }
    if (data.containsKey('step')) {
      context.handle(
        _stepMeta,
        step.isAcceptableOrUnknown(data['step']!, _stepMeta),
      );
    }
    if (data.containsKey('pad_width')) {
      context.handle(
        _padWidthMeta,
        padWidth.isAcceptableOrUnknown(data['pad_width']!, _padWidthMeta),
      );
    }
    if (data.containsKey('prefix')) {
      context.handle(
        _prefixMeta,
        prefix.isAcceptableOrUnknown(data['prefix']!, _prefixMeta),
      );
    }
    if (data.containsKey('suffix')) {
      context.handle(
        _suffixMeta,
        suffix.isAcceptableOrUnknown(data['suffix']!, _suffixMeta),
      );
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    return context;
  }

  @override
  Set<i0.GeneratedColumn> get $primaryKey => {id};
  @override
  i1.SerialCountersTableData map(
    Map<String, dynamic> data, {
    String? tablePrefix,
  }) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return i1.SerialCountersTableData(
      id: attachedDatabase.typeMapping.read(
        i0.DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      key: attachedDatabase.typeMapping.read(
        i0.DriftSqlType.string,
        data['${effectivePrefix}key'],
      )!,
      scope: attachedDatabase.typeMapping.read(
        i0.DriftSqlType.string,
        data['${effectivePrefix}scope'],
      )!,
      scopeRefId: attachedDatabase.typeMapping.read(
        i0.DriftSqlType.string,
        data['${effectivePrefix}scope_ref_id'],
      ),
      currentValue: attachedDatabase.typeMapping.read(
        i0.DriftSqlType.int,
        data['${effectivePrefix}current_value'],
      )!,
      step: attachedDatabase.typeMapping.read(
        i0.DriftSqlType.int,
        data['${effectivePrefix}step'],
      )!,
      padWidth: attachedDatabase.typeMapping.read(
        i0.DriftSqlType.int,
        data['${effectivePrefix}pad_width'],
      )!,
      prefix: attachedDatabase.typeMapping.read(
        i0.DriftSqlType.string,
        data['${effectivePrefix}prefix'],
      )!,
      suffix: attachedDatabase.typeMapping.read(
        i0.DriftSqlType.string,
        data['${effectivePrefix}suffix'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        i0.DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $SerialCountersTableTable createAlias(String alias) {
    return $SerialCountersTableTable(attachedDatabase, alias);
  }
}

class SerialCountersTableData extends i0.DataClass
    implements i0.Insertable<i1.SerialCountersTableData> {
  final String id;
  final String key;
  final String scope;
  final String? scopeRefId;
  final int currentValue;
  final int step;
  final int padWidth;
  final String prefix;
  final String suffix;
  final DateTime updatedAt;
  const SerialCountersTableData({
    required this.id,
    required this.key,
    required this.scope,
    this.scopeRefId,
    required this.currentValue,
    required this.step,
    required this.padWidth,
    required this.prefix,
    required this.suffix,
    required this.updatedAt,
  });
  @override
  Map<String, i0.Expression> toColumns(bool nullToAbsent) {
    final map = <String, i0.Expression>{};
    map['id'] = i0.Variable<String>(id);
    map['key'] = i0.Variable<String>(key);
    map['scope'] = i0.Variable<String>(scope);
    if (!nullToAbsent || scopeRefId != null) {
      map['scope_ref_id'] = i0.Variable<String>(scopeRefId);
    }
    map['current_value'] = i0.Variable<int>(currentValue);
    map['step'] = i0.Variable<int>(step);
    map['pad_width'] = i0.Variable<int>(padWidth);
    map['prefix'] = i0.Variable<String>(prefix);
    map['suffix'] = i0.Variable<String>(suffix);
    map['updated_at'] = i0.Variable<DateTime>(updatedAt);
    return map;
  }

  i1.SerialCountersTableCompanion toCompanion(bool nullToAbsent) {
    return i1.SerialCountersTableCompanion(
      id: i0.Value(id),
      key: i0.Value(key),
      scope: i0.Value(scope),
      scopeRefId: scopeRefId == null && nullToAbsent
          ? const i0.Value.absent()
          : i0.Value(scopeRefId),
      currentValue: i0.Value(currentValue),
      step: i0.Value(step),
      padWidth: i0.Value(padWidth),
      prefix: i0.Value(prefix),
      suffix: i0.Value(suffix),
      updatedAt: i0.Value(updatedAt),
    );
  }

  factory SerialCountersTableData.fromJson(
    Map<String, dynamic> json, {
    i0.ValueSerializer? serializer,
  }) {
    serializer ??= i0.driftRuntimeOptions.defaultSerializer;
    return SerialCountersTableData(
      id: serializer.fromJson<String>(json['id']),
      key: serializer.fromJson<String>(json['key']),
      scope: serializer.fromJson<String>(json['scope']),
      scopeRefId: serializer.fromJson<String?>(json['scopeRefId']),
      currentValue: serializer.fromJson<int>(json['currentValue']),
      step: serializer.fromJson<int>(json['step']),
      padWidth: serializer.fromJson<int>(json['padWidth']),
      prefix: serializer.fromJson<String>(json['prefix']),
      suffix: serializer.fromJson<String>(json['suffix']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({i0.ValueSerializer? serializer}) {
    serializer ??= i0.driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'key': serializer.toJson<String>(key),
      'scope': serializer.toJson<String>(scope),
      'scopeRefId': serializer.toJson<String?>(scopeRefId),
      'currentValue': serializer.toJson<int>(currentValue),
      'step': serializer.toJson<int>(step),
      'padWidth': serializer.toJson<int>(padWidth),
      'prefix': serializer.toJson<String>(prefix),
      'suffix': serializer.toJson<String>(suffix),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  i1.SerialCountersTableData copyWith({
    String? id,
    String? key,
    String? scope,
    i0.Value<String?> scopeRefId = const i0.Value.absent(),
    int? currentValue,
    int? step,
    int? padWidth,
    String? prefix,
    String? suffix,
    DateTime? updatedAt,
  }) => i1.SerialCountersTableData(
    id: id ?? this.id,
    key: key ?? this.key,
    scope: scope ?? this.scope,
    scopeRefId: scopeRefId.present ? scopeRefId.value : this.scopeRefId,
    currentValue: currentValue ?? this.currentValue,
    step: step ?? this.step,
    padWidth: padWidth ?? this.padWidth,
    prefix: prefix ?? this.prefix,
    suffix: suffix ?? this.suffix,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  SerialCountersTableData copyWithCompanion(
    i1.SerialCountersTableCompanion data,
  ) {
    return SerialCountersTableData(
      id: data.id.present ? data.id.value : this.id,
      key: data.key.present ? data.key.value : this.key,
      scope: data.scope.present ? data.scope.value : this.scope,
      scopeRefId: data.scopeRefId.present
          ? data.scopeRefId.value
          : this.scopeRefId,
      currentValue: data.currentValue.present
          ? data.currentValue.value
          : this.currentValue,
      step: data.step.present ? data.step.value : this.step,
      padWidth: data.padWidth.present ? data.padWidth.value : this.padWidth,
      prefix: data.prefix.present ? data.prefix.value : this.prefix,
      suffix: data.suffix.present ? data.suffix.value : this.suffix,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SerialCountersTableData(')
          ..write('id: $id, ')
          ..write('key: $key, ')
          ..write('scope: $scope, ')
          ..write('scopeRefId: $scopeRefId, ')
          ..write('currentValue: $currentValue, ')
          ..write('step: $step, ')
          ..write('padWidth: $padWidth, ')
          ..write('prefix: $prefix, ')
          ..write('suffix: $suffix, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    key,
    scope,
    scopeRefId,
    currentValue,
    step,
    padWidth,
    prefix,
    suffix,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is i1.SerialCountersTableData &&
          other.id == this.id &&
          other.key == this.key &&
          other.scope == this.scope &&
          other.scopeRefId == this.scopeRefId &&
          other.currentValue == this.currentValue &&
          other.step == this.step &&
          other.padWidth == this.padWidth &&
          other.prefix == this.prefix &&
          other.suffix == this.suffix &&
          other.updatedAt == this.updatedAt);
}

class SerialCountersTableCompanion
    extends i0.UpdateCompanion<i1.SerialCountersTableData> {
  final i0.Value<String> id;
  final i0.Value<String> key;
  final i0.Value<String> scope;
  final i0.Value<String?> scopeRefId;
  final i0.Value<int> currentValue;
  final i0.Value<int> step;
  final i0.Value<int> padWidth;
  final i0.Value<String> prefix;
  final i0.Value<String> suffix;
  final i0.Value<DateTime> updatedAt;
  final i0.Value<int> rowid;
  const SerialCountersTableCompanion({
    this.id = const i0.Value.absent(),
    this.key = const i0.Value.absent(),
    this.scope = const i0.Value.absent(),
    this.scopeRefId = const i0.Value.absent(),
    this.currentValue = const i0.Value.absent(),
    this.step = const i0.Value.absent(),
    this.padWidth = const i0.Value.absent(),
    this.prefix = const i0.Value.absent(),
    this.suffix = const i0.Value.absent(),
    this.updatedAt = const i0.Value.absent(),
    this.rowid = const i0.Value.absent(),
  });
  SerialCountersTableCompanion.insert({
    required String id,
    required String key,
    required String scope,
    this.scopeRefId = const i0.Value.absent(),
    this.currentValue = const i0.Value.absent(),
    this.step = const i0.Value.absent(),
    this.padWidth = const i0.Value.absent(),
    this.prefix = const i0.Value.absent(),
    this.suffix = const i0.Value.absent(),
    required DateTime updatedAt,
    this.rowid = const i0.Value.absent(),
  }) : id = i0.Value(id),
       key = i0.Value(key),
       scope = i0.Value(scope),
       updatedAt = i0.Value(updatedAt);
  static i0.Insertable<i1.SerialCountersTableData> custom({
    i0.Expression<String>? id,
    i0.Expression<String>? key,
    i0.Expression<String>? scope,
    i0.Expression<String>? scopeRefId,
    i0.Expression<int>? currentValue,
    i0.Expression<int>? step,
    i0.Expression<int>? padWidth,
    i0.Expression<String>? prefix,
    i0.Expression<String>? suffix,
    i0.Expression<DateTime>? updatedAt,
    i0.Expression<int>? rowid,
  }) {
    return i0.RawValuesInsertable({
      if (id != null) 'id': id,
      if (key != null) 'key': key,
      if (scope != null) 'scope': scope,
      if (scopeRefId != null) 'scope_ref_id': scopeRefId,
      if (currentValue != null) 'current_value': currentValue,
      if (step != null) 'step': step,
      if (padWidth != null) 'pad_width': padWidth,
      if (prefix != null) 'prefix': prefix,
      if (suffix != null) 'suffix': suffix,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  i1.SerialCountersTableCompanion copyWith({
    i0.Value<String>? id,
    i0.Value<String>? key,
    i0.Value<String>? scope,
    i0.Value<String?>? scopeRefId,
    i0.Value<int>? currentValue,
    i0.Value<int>? step,
    i0.Value<int>? padWidth,
    i0.Value<String>? prefix,
    i0.Value<String>? suffix,
    i0.Value<DateTime>? updatedAt,
    i0.Value<int>? rowid,
  }) {
    return i1.SerialCountersTableCompanion(
      id: id ?? this.id,
      key: key ?? this.key,
      scope: scope ?? this.scope,
      scopeRefId: scopeRefId ?? this.scopeRefId,
      currentValue: currentValue ?? this.currentValue,
      step: step ?? this.step,
      padWidth: padWidth ?? this.padWidth,
      prefix: prefix ?? this.prefix,
      suffix: suffix ?? this.suffix,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, i0.Expression> toColumns(bool nullToAbsent) {
    final map = <String, i0.Expression>{};
    if (id.present) {
      map['id'] = i0.Variable<String>(id.value);
    }
    if (key.present) {
      map['key'] = i0.Variable<String>(key.value);
    }
    if (scope.present) {
      map['scope'] = i0.Variable<String>(scope.value);
    }
    if (scopeRefId.present) {
      map['scope_ref_id'] = i0.Variable<String>(scopeRefId.value);
    }
    if (currentValue.present) {
      map['current_value'] = i0.Variable<int>(currentValue.value);
    }
    if (step.present) {
      map['step'] = i0.Variable<int>(step.value);
    }
    if (padWidth.present) {
      map['pad_width'] = i0.Variable<int>(padWidth.value);
    }
    if (prefix.present) {
      map['prefix'] = i0.Variable<String>(prefix.value);
    }
    if (suffix.present) {
      map['suffix'] = i0.Variable<String>(suffix.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = i0.Variable<DateTime>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = i0.Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SerialCountersTableCompanion(')
          ..write('id: $id, ')
          ..write('key: $key, ')
          ..write('scope: $scope, ')
          ..write('scopeRefId: $scopeRefId, ')
          ..write('currentValue: $currentValue, ')
          ..write('step: $step, ')
          ..write('padWidth: $padWidth, ')
          ..write('prefix: $prefix, ')
          ..write('suffix: $suffix, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}
