/// Clean Architecture repository ports decoupling domain/server from storage.
library;

import 'package:mta_label_domain/mta_label_domain.dart';

abstract interface class BaseTemplateRepository {
  Future<List<BaseTemplate>> listAll();
  Future<BaseTemplate?> findById(String id);
  Future<BaseTemplate> upsert(BaseTemplate template);
  Future<void> deleteById(String id);
}

abstract interface class ProductVariantRepository {
  Future<List<ProductVariant>> listByBaseTemplate(String baseTemplateId);
  Future<List<ProductVariant>> listAll();
  Future<ProductVariant?> findById(String id);
  Future<ProductVariant> upsert(ProductVariant variant);
  Future<void> deleteById(String id);
}

abstract interface class PrinterRepository {
  Future<List<PrinterProfile>> listAll();
  Future<PrinterProfile?> findById(String id);
  Future<PrinterProfile> upsert(PrinterProfile printer);
  Future<void> deleteById(String id);
}

abstract interface class PrintJobRepository {
  Future<List<PrintJobRecord>> listRecent({
    int limit = 100,
    String? printerId,
    String? baseTemplateId,
    String? variantId,
    PrintJobStatus? status,
  });
  Future<PrintJobRecord?> findById(String id);
  Future<PrintJobRecord> insert(PrintJobRecord job);
  Future<PrintJobRecord> update(PrintJobRecord job);
}

/// Result of atomically allocating [count] sequential serial counter values.
class AllocatedCounterRange {
  const AllocatedCounterRange({
    required this.counter,
    required this.values,
    required this.formattedValues,
  });

  final SerialCounter counter;
  final List<int> values;
  final List<String> formattedValues;

  String get rangeSummary => formattedValues.isEmpty
      ? ''
      : (formattedValues.length == 1
            ? formattedValues.first
            : '${formattedValues.first}..${formattedValues.last}');
}

abstract interface class SerialCounterRepository {
  Future<List<SerialCounter>> listAll();
  Future<SerialCounter?> findByScope({
    required String key,
    required CounterScope scope,
    String? scopeRefId,
  });
  Future<SerialCounter> upsert(SerialCounter counter);

  /// Atomically increments a counter in a DB transaction and returns the
  /// reserved sequence for [count] labels, preventing duplicate serials under
  /// concurrent print requests.
  Future<AllocatedCounterRange> allocateNext({
    required String key,
    required CounterScope scope,
    String? scopeRefId,
    required int count,
    CounterConfig? defaults,
  });

  /// Atomically persists [lastUsedValue] for a counter after a print job
  /// succeeds, creating the counter record with [defaults] if absent.
  Future<SerialCounter> commitLastUsedValue({
    required String key,
    required CounterScope scope,
    String? scopeRefId,
    required int lastUsedValue,
    CounterConfig? defaults,
  });
}
