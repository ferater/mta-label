/// Drift implementations of all SOLID repository ports from `mta_core_contracts`.
library;

import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:mta_core_contracts/mta_core_contracts.dart';
import 'package:mta_label_domain/mta_label_domain.dart';

import 'database.dart';
import 'tables.drift.dart';

class DriftPrinterRepository implements PrinterRepository {
  const DriftPrinterRepository(this._db);
  final MtaServerDatabase _db;

  @override
  Future<List<PrinterProfile>> listAll() async {
    final rows = await (_db.select(
      _db.printersTable,
    )..orderBy([(t) => OrderingTerm.asc(t.name)])).get();
    return rows.map(_toDomain).toList(growable: false);
  }

  @override
  Future<PrinterProfile?> findById(String id) async {
    final row = await (_db.select(
      _db.printersTable,
    )..where((t) => t.id.equals(id))).getSingleOrNull();
    return row == null ? null : _toDomain(row);
  }

  @override
  Future<PrinterProfile> upsert(PrinterProfile printer) async {
    await _db
        .into(_db.printersTable)
        .insertOnConflictUpdate(
          PrintersTableCompanion.insert(
            id: printer.id,
            name: printer.name,
            model: Value(printer.model),
            protocolId: printer.protocolId,
            transportType: Value(printer.transportType),
            host: Value(printer.host),
            port: Value(printer.port),
            dpi: Value(printer.dpi),
            maxWidthUm: Value(printer.maxWidthUm),
            textRenderMode: Value(printer.textRenderMode.name),
            residentUnicodeFontName: Value(printer.residentUnicodeFontName),
            isActive: Value(printer.isActive),
            updatedAt: printer.updatedAt.toUtc(),
          ),
        );
    return printer;
  }

  @override
  Future<void> deleteById(String id) async {
    await (_db.delete(_db.printersTable)..where((t) => t.id.equals(id))).go();
  }

  PrinterProfile _toDomain(PrintersTableData r) => PrinterProfile(
    id: r.id,
    name: r.name,
    model: r.model,
    protocolId: r.protocolId,
    transportType: r.transportType,
    host: r.host,
    port: r.port,
    dpi: r.dpi,
    maxWidthUm: r.maxWidthUm,
    textRenderMode: TextRenderMode.fromName(r.textRenderMode),
    residentUnicodeFontName: r.residentUnicodeFontName,
    isActive: r.isActive,
    updatedAt: r.updatedAt,
  );
}

class DriftBaseTemplateRepository implements BaseTemplateRepository {
  const DriftBaseTemplateRepository(this._db);
  final MtaServerDatabase _db;

  @override
  Future<List<BaseTemplate>> listAll() async {
    final rows = await (_db.select(
      _db.baseTemplatesTable,
    )..orderBy([(t) => OrderingTerm.desc(t.updatedAt)])).get();
    return rows.map(_toDomain).toList(growable: false);
  }

  @override
  Future<BaseTemplate?> findById(String id) async {
    final row = await (_db.select(
      _db.baseTemplatesTable,
    )..where((t) => t.id.equals(id))).getSingleOrNull();
    return row == null ? null : _toDomain(row);
  }

  @override
  Future<BaseTemplate> upsert(BaseTemplate template) async {
    await _db
        .into(_db.baseTemplatesTable)
        .insertOnConflictUpdate(
          BaseTemplatesTableCompanion.insert(
            id: template.id,
            name: template.name,
            description: Value(template.description),
            defaultPrinterId: Value(template.defaultPrinterId),
            mediaSpecJson: jsonEncode(template.media.toJson()),
            elementsJson: jsonEncode(
              template.elements.map((k, v) => MapEntry(k, v.toJson())),
            ),
            elementOrderJson: jsonEncode(template.elementOrder),
            defaultFieldValuesJson: Value(
              jsonEncode(template.defaultFieldValues),
            ),
            counterDefaultsJson: Value(
              jsonEncode(
                template.counterDefaults.map((k, v) => MapEntry(k, v.toJson())),
              ),
            ),
            computedFieldsJson: Value(
              jsonEncode(
                template.computedFields.map((k, v) => MapEntry(k, v.toJson())),
              ),
            ),
            historyVisibleFieldsJson: Value(
              jsonEncode(template.historyVisibleFields),
            ),
            version: Value(template.version),
            createdAt: template.createdAt.toUtc(),
            updatedAt: template.updatedAt.toUtc(),
          ),
        );
    return template;
  }

  @override
  Future<void> deleteById(String id) async {
    await (_db.delete(
      _db.baseTemplatesTable,
    )..where((t) => t.id.equals(id))).go();
  }

  BaseTemplate _toDomain(BaseTemplatesTableData r) {
    final mediaJson =
        (jsonDecode(r.mediaSpecJson) as Map).cast<String, Object?>();
    final elementsRaw =
        (jsonDecode(r.elementsJson) as Map).cast<String, Object?>();
    final orderRaw = (jsonDecode(r.elementOrderJson) as List)
        .map((e) => e.toString())
        .toList(growable: false);
    final defaultFieldsRaw = (jsonDecode(r.defaultFieldValuesJson) as Map).map(
      (k, v) => MapEntry(k.toString(), v.toString()),
    );
    final counterDefaultsRaw =
        (jsonDecode(r.counterDefaultsJson) as Map).map(
          (k, v) => MapEntry(
            k.toString(),
            CounterConfig.fromJson((v as Map).cast<String, Object?>()),
          ),
        );
    final computedFieldsRaw =
        (jsonDecode(r.computedFieldsJson) as Map).map(
          (k, v) => MapEntry(
            k.toString(),
            ComputedFieldDefinition.fromJson(
              (v as Map).cast<String, Object?>(),
            ),
          ),
        );
    final historyFieldsRaw =
        (jsonDecode(r.historyVisibleFieldsJson) as List)
            .map((e) => e.toString())
            .where((e) => e.isNotEmpty)
            .toList(growable: false);
    return BaseTemplate(
      id: r.id,
      name: r.name,
      description: r.description,
      defaultPrinterId: r.defaultPrinterId,
      media: MediaSpec.fromJson(mediaJson),
      elements: elementsRaw.map(
        (k, v) => MapEntry(
          k,
          LabelElement.fromJson((v as Map).cast<String, Object?>()),
        ),
      ),
      elementOrder: orderRaw,
      defaultFieldValues: defaultFieldsRaw,
      counterDefaults: counterDefaultsRaw,
      computedFields: computedFieldsRaw,
      historyVisibleFields: historyFieldsRaw,
      version: r.version,
      createdAt: r.createdAt,
      updatedAt: r.updatedAt,
    );
  }
}

class DriftProductVariantRepository implements ProductVariantRepository {
  const DriftProductVariantRepository(this._db);
  final MtaServerDatabase _db;

  @override
  Future<List<ProductVariant>> listByBaseTemplate(String baseTemplateId) async {
    final rows =
        await (_db.select(_db.productVariantsTable)
              ..where((t) => t.baseTemplateId.equals(baseTemplateId))
              ..orderBy([(t) => OrderingTerm.asc(t.sku)]))
            .get();
    return rows.map(_toDomain).toList(growable: false);
  }

  @override
  Future<List<ProductVariant>> listAll() async {
    final rows = await (_db.select(
      _db.productVariantsTable,
    )..orderBy([(t) => OrderingTerm.asc(t.sku)])).get();
    return rows.map(_toDomain).toList(growable: false);
  }

  @override
  Future<ProductVariant?> findById(String id) async {
    final row = await (_db.select(
      _db.productVariantsTable,
    )..where((t) => t.id.equals(id))).getSingleOrNull();
    return row == null ? null : _toDomain(row);
  }

  @override
  Future<ProductVariant> upsert(ProductVariant variant) async {
    await _db
        .into(_db.productVariantsTable)
        .insertOnConflictUpdate(
          ProductVariantsTableCompanion.insert(
            id: variant.id,
            baseTemplateId: variant.baseTemplateId,
            sku: variant.sku,
            name: variant.name,
            defaultPrinterIdOverride: Value(variant.defaultPrinterIdOverride),
            fieldValuesJson: Value(jsonEncode(variant.fieldValues)),
            overridesJson: Value(jsonEncode(variant.overrides)),
            hiddenElementIdsJson: Value(
              jsonEncode(variant.hiddenElementIds.toList(growable: false)),
            ),
            addedElementsJson: Value(
              jsonEncode(
                variant.addedElements.map((k, v) => MapEntry(k, v.toJson())),
              ),
            ),
            elementOrderOverrideJson: Value(
              variant.elementOrderOverride == null
                  ? null
                  : jsonEncode(variant.elementOrderOverride),
            ),
            version: Value(variant.version),
            createdAt: variant.createdAt.toUtc(),
            updatedAt: variant.updatedAt.toUtc(),
          ),
        );
    return variant;
  }

  @override
  Future<void> deleteById(String id) async {
    await (_db.delete(
      _db.productVariantsTable,
    )..where((t) => t.id.equals(id))).go();
  }

  ProductVariant _toDomain(ProductVariantsTableData r) {
    final fields = (jsonDecode(r.fieldValuesJson) as Map).map(
      (k, v) => MapEntry(k.toString(), v.toString()),
    );
    final rawOverrides = (jsonDecode(r.overridesJson) as Map);
    final overrides = <String, Map<String, Object?>>{
      for (final e in rawOverrides.entries)
        e.key.toString(): (e.value as Map).cast<String, Object?>(),
    };
    final hidden = (jsonDecode(r.hiddenElementIdsJson) as List)
        .map((e) => e.toString())
        .toSet();
    final rawAdded =
        (jsonDecode(r.addedElementsJson) as Map).cast<String, Object?>();
    final orderOverride = r.elementOrderOverrideJson == null
        ? null
        : (jsonDecode(r.elementOrderOverrideJson!) as List)
              .map((e) => e.toString())
              .toList(growable: false);

    return ProductVariant(
      id: r.id,
      baseTemplateId: r.baseTemplateId,
      sku: r.sku,
      name: r.name,
      defaultPrinterIdOverride: r.defaultPrinterIdOverride,
      fieldValues: fields,
      overrides: overrides,
      hiddenElementIds: hidden,
      addedElements: rawAdded.map(
        (k, v) => MapEntry(
          k,
          LabelElement.fromJson((v as Map).cast<String, Object?>()),
        ),
      ),
      elementOrderOverride: orderOverride,
      version: r.version,
      createdAt: r.createdAt,
      updatedAt: r.updatedAt,
    );
  }
}

class DriftPrintJobRepository implements PrintJobRepository {
  const DriftPrintJobRepository(this._db);
  final MtaServerDatabase _db;

  @override
  Future<List<PrintJobRecord>> listRecent({
    int limit = 100,
    String? printerId,
    String? baseTemplateId,
    String? variantId,
    PrintJobStatus? status,
  }) async {
    final query = _db.select(_db.printJobsTable)
      ..orderBy([(t) => OrderingTerm.desc(t.createdAt)])
      ..limit(limit);
    if (printerId != null) {
      query.where((t) => t.printerId.equals(printerId));
    }
    if (baseTemplateId != null) {
      query.where((t) => t.baseTemplateId.equals(baseTemplateId));
    }
    if (variantId != null) {
      query.where((t) => t.variantId.equals(variantId));
    }
    if (status != null) {
      query.where((t) => t.status.equals(status.name));
    }
    final rows = await query.get();
    return rows.map(_toDomain).toList(growable: false);
  }

  @override
  Future<PrintJobRecord?> findById(String id) async {
    final row = await (_db.select(
      _db.printJobsTable,
    )..where((t) => t.id.equals(id))).getSingleOrNull();
    return row == null ? null : _toDomain(row);
  }

  @override
  Future<PrintJobRecord> insert(PrintJobRecord job) async {
    await _db
        .into(_db.printJobsTable)
        .insert(
          PrintJobsTableCompanion.insert(
            id: job.id,
            baseTemplateId: job.baseTemplateId,
            variantId: Value(job.variantId),
            printerId: job.printerId,
            printerNameSnapshot: job.printerNameSnapshot,
            protocolUsed: job.protocolUsed,
            copies: Value(job.copies),
            status: job.status.name,
            errorMessage: Value(job.errorMessage),
            resolvedDataSnapshotJson: Value(
              jsonEncode(job.resolvedDataSnapshot),
            ),
            counterRangeUsed: Value(job.counterRangeUsed),
            createdAt: job.createdAt.toUtc(),
            completedAt: Value(job.completedAt?.toUtc()),
          ),
        );
    return job;
  }

  @override
  Future<PrintJobRecord> update(PrintJobRecord job) async {
    await (_db.update(
      _db.printJobsTable,
    )..where((t) => t.id.equals(job.id))).write(
      PrintJobsTableCompanion(
        status: Value(job.status.name),
        errorMessage: Value(job.errorMessage),
        resolvedDataSnapshotJson: Value(
          jsonEncode(job.resolvedDataSnapshot),
        ),
        counterRangeUsed: Value(job.counterRangeUsed),
        completedAt: Value(job.completedAt?.toUtc()),
      ),
    );
    return job;
  }

  PrintJobRecord _toDomain(PrintJobsTableData r) {
    final snapshot = (jsonDecode(r.resolvedDataSnapshotJson) as Map).map(
      (k, v) => MapEntry(k.toString(), v.toString()),
    );
    return PrintJobRecord(
      id: r.id,
      baseTemplateId: r.baseTemplateId,
      variantId: r.variantId,
      printerId: r.printerId,
      printerNameSnapshot: r.printerNameSnapshot,
      protocolUsed: r.protocolUsed,
      copies: r.copies,
      status: PrintJobStatus.fromName(r.status),
      errorMessage: r.errorMessage,
      resolvedDataSnapshot: snapshot,
      counterRangeUsed: r.counterRangeUsed,
      createdAt: r.createdAt,
      completedAt: r.completedAt,
    );
  }
}

class DriftSerialCounterRepository implements SerialCounterRepository {
  const DriftSerialCounterRepository(this._db);
  final MtaServerDatabase _db;

  @override
  Future<List<SerialCounter>> listAll() async {
    final rows = await _db.select(_db.serialCountersTable).get();
    return rows.map(_toDomain).toList(growable: false);
  }

  @override
  Future<SerialCounter?> findByScope({
    required String key,
    required CounterScope scope,
    String? scopeRefId,
  }) async {
    final query = _db.select(_db.serialCountersTable)
      ..where((t) => t.key.equals(key) & t.scope.equals(scope.name));
    if (scopeRefId == null) {
      query.where((t) => t.scopeRefId.isNull());
    } else {
      query.where((t) => t.scopeRefId.equals(scopeRefId));
    }
    final row = await query.getSingleOrNull();
    return row == null ? null : _toDomain(row);
  }

  @override
  Future<SerialCounter> upsert(SerialCounter counter) async {
    await _db
        .into(_db.serialCountersTable)
        .insertOnConflictUpdate(
          SerialCountersTableCompanion.insert(
            id: counter.id,
            key: counter.key,
            scope: counter.scope.name,
            scopeRefId: Value(counter.scopeRefId),
            currentValue: Value(counter.currentValue),
            step: Value(counter.step),
            padWidth: Value(counter.padWidth),
            prefix: Value(counter.prefix),
            suffix: Value(counter.suffix),
            updatedAt: counter.updatedAt.toUtc(),
          ),
        );
    return counter;
  }

  @override
  Future<AllocatedCounterRange> allocateNext({
    required String key,
    required CounterScope scope,
    String? scopeRefId,
    required int count,
    CounterConfig? defaults,
  }) {
    final safeCount = count < 1 ? 1 : count;
    final cfg = defaults ?? const CounterConfig();
    return _db.transaction(() async {
      final now = DateTime.now().toUtc();
      var counter = await findByScope(
        key: key,
        scope: scope,
        scopeRefId: scopeRefId,
      );
      if (counter == null) {
        final generatedId =
            'cnt_${scope.name}_${scopeRefId ?? 'global'}_$key';
        counter = SerialCounter(
          id: generatedId,
          key: key,
          scope: scope,
          scopeRefId: scopeRefId,
          currentValue: cfg.startValue - cfg.step,
          step: cfg.step,
          padWidth: cfg.padWidth,
          prefix: cfg.prefix,
          suffix: cfg.suffix,
          updatedAt: now,
        );
      } else if (defaults != null) {
        counter = counter.copyWith(
          step: cfg.step,
          padWidth: cfg.padWidth,
          prefix: cfg.prefix,
          suffix: cfg.suffix,
        );
      }

      final values = <int>[];
      final formatted = <String>[];
      var nextVal = counter.currentValue;
      for (var i = 0; i < safeCount; i++) {
        nextVal += counter.step;
        values.add(nextVal);
        formatted.add(counter.formatValue(nextVal));
      }

      final updated = counter.copyWith(currentValue: nextVal, updatedAt: now);
      await upsert(updated);

      return AllocatedCounterRange(
        counter: updated,
        values: List<int>.unmodifiable(values),
        formattedValues: List<String>.unmodifiable(formatted),
      );
    });
  }

  @override
  Future<SerialCounter> commitLastUsedValue({
    required String key,
    required CounterScope scope,
    String? scopeRefId,
    required int lastUsedValue,
    CounterConfig? defaults,
  }) {
    final cfg = defaults ?? const CounterConfig();
    return _db.transaction(() async {
      final now = DateTime.now().toUtc();
      final existing = await findByScope(
        key: key,
        scope: scope,
        scopeRefId: scopeRefId,
      );
      final SerialCounter updated;
      if (existing == null) {
        final generatedId =
            'cnt_${scope.name}_${scopeRefId ?? 'global'}_$key';
        updated = SerialCounter(
          id: generatedId,
          key: key,
          scope: scope,
          scopeRefId: scopeRefId,
          currentValue: lastUsedValue,
          step: cfg.step,
          padWidth: cfg.padWidth,
          prefix: cfg.prefix,
          suffix: cfg.suffix,
          updatedAt: now,
        );
      } else {
        updated = existing.copyWith(
          currentValue: lastUsedValue,
          step: defaults != null ? cfg.step : existing.step,
          padWidth: defaults != null ? cfg.padWidth : existing.padWidth,
          prefix: defaults != null ? cfg.prefix : existing.prefix,
          suffix: defaults != null ? cfg.suffix : existing.suffix,
          updatedAt: now,
        );
      }
      await upsert(updated);
      return updated;
    });
  }

  SerialCounter _toDomain(SerialCountersTableData r) => SerialCounter(
    id: r.id,
    key: r.key,
    scope: CounterScope.fromName(r.scope),
    scopeRefId: r.scopeRefId,
    currentValue: r.currentValue,
    step: r.step,
    padWidth: r.padWidth,
    prefix: r.prefix,
    suffix: r.suffix,
    updatedAt: r.updatedAt,
  );
}
