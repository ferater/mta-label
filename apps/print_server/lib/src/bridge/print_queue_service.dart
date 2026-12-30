/// Per-printer FIFO print queue, atomic serial allocation, and audit logging.
library;

import 'dart:async';
import 'dart:typed_data';

import 'package:mta_api_contracts/mta_api_contracts.dart';
import 'package:mta_core_contracts/mta_core_contracts.dart';
import 'package:mta_label_domain/mta_label_domain.dart';

import 'event_hub.dart';

/// Orchestrates compilation, atomic serial counter reservation, per-printer
/// FIFO TCP 9100 delivery, and persistent print history logging.
class PrintQueueService {
  PrintQueueService({
    required BaseTemplateRepository baseTemplates,
    required ProductVariantRepository variants,
    required PrinterRepository printers,
    required PrintJobRepository printJobs,
    required SerialCounterRepository counters,
    required PluginRegistry<PrinterCompiler> compilers,
    required PluginRegistry<PrinterTransport> transports,
    required ServerEventHub eventHub,
    TextRasterizer? textRasterizer,
    ImageRasterizer? imageRasterizer,
    TemplateInheritanceResolver inheritanceResolver =
        const TemplateInheritanceResolver(),
    VariableEngine variableEngine = const VariableEngine(),
  }) : _baseTemplates = baseTemplates,
       _variants = variants,
       _printers = printers,
       _printJobs = printJobs,
       _counters = counters,
       _compilers = compilers,
       _transports = transports,
       _eventHub = eventHub,
       _textRasterizer = textRasterizer,
       _imageRasterizer = imageRasterizer,
       _inheritance = inheritanceResolver,
       _variables = variableEngine;

  final BaseTemplateRepository _baseTemplates;
  final ProductVariantRepository _variants;
  final PrinterRepository _printers;
  final PrintJobRepository _printJobs;
  final SerialCounterRepository _counters;
  final PluginRegistry<PrinterCompiler> _compilers;
  final PluginRegistry<PrinterTransport> _transports;
  final ServerEventHub _eventHub;
  final TextRasterizer? _textRasterizer;
  final ImageRasterizer? _imageRasterizer;
  final TemplateInheritanceResolver _inheritance;
  final VariableEngine _variables;

  /// Per-printer serialized FIFO chain preventing interleaved socket streams.
  final Map<String, Future<void>> _printerChains = <String, Future<void>>{};
  int _jobSeq = 0;

  /// Compiles a label preview (ZPL/TSPL/EasyPlug/PDF bytes) without queueing
  /// or incrementing persistent serial counters.
  Future<CompiledPrintPayload> compilePreview(
    CreatePrintJobRequest request,
  ) async {
    final resolved = await _resolveTemplateAndPrinter(request);
    final counterKeys = _variables.extractCounterKeys(
      resolved.effective.elements,
      printableOnly: true,
      computedFields: resolved.base.computedFields,
    );
    final previewCounters = <String, String>{};
    for (final key in counterKeys) {
      final plan = await _planCounterSequence(
        key: key,
        resolved: resolved,
        request: request,
        copies: 1,
      );
      previewCounters[key] = plan.formattedValues.first;
    }

    final ir = orientResolvedLabel(
      _variables.buildResolvedLabel(
        effective: resolved.effective,
        runtimeData: request.runtimeData,
        counterValues: previewCounters,
        copies: request.copies < 1 ? 1 : request.copies,
      ),
      overrideOrientation: request.printOrientationOverride,
    );
    final protocolId = request.protocolOverride ?? resolved.printer.protocolId;
    final compiler = _compilers.getRequired(protocolId);
    return compiler.compile(
      ir,
      resolved.printer,
      options: CompileOptions(
        textRasterizer: _textRasterizer,
        imageRasterizer: _imageRasterizer,
      ),
    );
  }

  /// Enqueues a driverless print job, persists history, allocates atomic serial
  /// counters, and dispatches through the target printer's FIFO queue.
  Future<PrintJobRecord> enqueueAndPrint(CreatePrintJobRequest request) async {
    final resolved = await _resolveTemplateAndPrinter(request);
    final copies = request.copies < 1 ? 1 : request.copies;
    final protocolId = request.protocolOverride ?? resolved.printer.protocolId;
    final compiler = _compilers.getRequired(protocolId);
    final transport = _transports.getRequired(resolved.printer.transportType);

    final now = DateTime.now().toUtc();
    final jobId = 'job_${now.microsecondsSinceEpoch}_${++_jobSeq}';
    final initialSnapshot = _variables.buildPrintDataSnapshot(
      effective: resolved.effective,
      runtimeData: request.runtimeData,
      now: now,
    );

    var job = PrintJobRecord(
      id: jobId,
      baseTemplateId: resolved.base.id,
      variantId: resolved.variant?.id,
      printerId: resolved.printer.id,
      printerNameSnapshot: resolved.printer.name,
      protocolUsed: protocolId,
      copies: copies,
      status: PrintJobStatus.queued,
      resolvedDataSnapshot: initialSnapshot,
      createdAt: now,
    );
    await _printJobs.insert(job);
    _broadcastJob(job);

    final resultCompleter = Completer<PrintJobRecord>();
    final prev = _printerChains[resolved.printer.id] ?? Future<void>.value();

    final next = prev.then((_) async {
      job = job.copyWith(status: PrintJobStatus.printing);
      await _printJobs.update(job);
      _broadcastJob(job);

      try {
        final counterKeys = _variables.extractCounterKeys(
          resolved.effective.elements,
          printableOnly: true,
          computedFields: resolved.base.computedFields,
        );

        final payloadBuilder = BytesBuilder(copy: false);
        final rangeSummaries = <String>[];
        final counterPlans = <String, _PlannedCounterSequence>{};

        if (counterKeys.isEmpty) {
          final ir = orientResolvedLabel(
            _variables.buildResolvedLabel(
              effective: resolved.effective,
              runtimeData: request.runtimeData,
              copies: copies,
            ),
            overrideOrientation: request.printOrientationOverride,
          );
          final compiled = await compiler.compile(
            ir,
            resolved.printer,
            options: CompileOptions(
              textRasterizer: _textRasterizer,
              imageRasterizer: _imageRasterizer,
            ),
          );
          payloadBuilder.add(compiled.bytes);
        } else {
          // Plan counter sequences BEFORE sending; persist to DB ONLY AFTER
          // transport.send succeeds so failed prints never advance counters.
          for (final key in counterKeys) {
            final plan = await _planCounterSequence(
              key: key,
              resolved: resolved,
              request: request,
              copies: copies,
            );
            counterPlans[key] = plan;
            rangeSummaries.add('$key:${plan.rangeSummary}');
          }

          for (var i = 0; i < copies; i++) {
            final rowCounters = {
              for (final e in counterPlans.entries)
                e.key: e.value.formattedValues[i],
            };
            final ir = orientResolvedLabel(
              _variables.buildResolvedLabel(
                effective: resolved.effective,
                runtimeData: request.runtimeData,
                counterValues: rowCounters,
                copies: 1,
              ),
              overrideOrientation: request.printOrientationOverride,
            );
            final compiled = await compiler.compile(
              ir,
              resolved.printer,
              options: CompileOptions(
                textRasterizer: _textRasterizer,
                imageRasterizer: _imageRasterizer,
              ),
            );
            payloadBuilder.add(compiled.bytes);
          }
        }

        await transport.send(
          printer: resolved.printer,
          payload: payloadBuilder.takeBytes(),
        );

        // Commit counter progress ONLY AFTER physical/network dispatch succeeds.
        for (final plan in counterPlans.values) {
          if (!plan.shouldPersist) continue;
          await _counters.commitLastUsedValue(
            key: plan.key,
            scope: plan.scope,
            scopeRefId: plan.scopeRefId,
            lastUsedValue: plan.lastValue,
            defaults: plan.effectiveConfig,
          );
        }

        final firstRowCounters = <String, String>{
          for (final e in counterPlans.entries)
            if (e.value.formattedValues.isNotEmpty)
              e.key: e.value.formattedValues.first,
        };
        final finalSnapshot = _variables.buildPrintDataSnapshot(
          effective: resolved.effective,
          runtimeData: request.runtimeData,
          counterValues: firstRowCounters,
          now: now,
        );

        job = job.copyWith(
          status: PrintJobStatus.completed,
          resolvedDataSnapshot: finalSnapshot,
          counterRangeUsed: rangeSummaries.isEmpty
              ? null
              : rangeSummaries.join(', '),
          completedAt: DateTime.now().toUtc(),
        );
      } on Object catch (err) {
        job = job.copyWith(
          status: PrintJobStatus.failed,
          errorMessage: err.toString(),
          completedAt: DateTime.now().toUtc(),
        );
      }

      await _printJobs.update(job);
      _broadcastJob(job);
      if (!resultCompleter.isCompleted) {
        resultCompleter.complete(job);
      }
    });

    _printerChains[resolved.printer.id] = next.catchError((_) {});
    return resultCompleter.future;
  }

  /// Reprints a historical print job either with its original serial number(s)
  /// without advancing DB counters ([ReprintCounterMode.sameNumber]) or with
  /// the next sequential counter value(s) ([ReprintCounterMode.nextNumber]).
  Future<PrintJobRecord> reprint(
    String jobId,
    ReprintJobRequest request,
  ) async {
    final original = await _printJobs.findById(jobId);
    if (original == null) {
      throw StateError('Print job not found: $jobId');
    }

    final runtimePrinterOverride =
        request.runtimePrinterIdOverride ?? original.printerId;
    final copies = request.copies ?? original.copies;

    final base = await _baseTemplates.findById(original.baseTemplateId);
    Map<String, int> counterStartOverrides = const {};
    var persistCounterOverrides = true;
    var reprintRuntimeData = original.resolvedDataSnapshot;

    if (request.counterMode == ReprintCounterMode.sameNumber &&
        original.counterRangeUsed != null &&
        original.counterRangeUsed!.isNotEmpty) {
      final parsedStarts = parseCounterStartValuesFromRange(
        original.counterRangeUsed,
        configs: base?.counterDefaults ?? const {},
      );
      if (parsedStarts.isNotEmpty) {
        counterStartOverrides = parsedStarts;
        persistCounterOverrides = false;
      }
    } else if (request.counterMode == ReprintCounterMode.nextNumber &&
        base != null &&
        base.computedFields.isNotEmpty) {
      // Allow computed fields (e.g. lot_no referencing a counter) to recompute
      // from the newly allocated sequential counter instead of reusing the old
      // snapshotted value.
      reprintRuntimeData = {
        for (final entry in original.resolvedDataSnapshot.entries)
          if (!base.computedFields.containsKey(entry.key))
            entry.key: entry.value,
      };
    }

    return enqueueAndPrint(
      CreatePrintJobRequest(
        baseTemplateId: original.baseTemplateId,
        variantId: original.variantId,
        runtimePrinterIdOverride: runtimePrinterOverride,
        copies: copies,
        runtimeData: reprintRuntimeData,
        counterStartOverrides: counterStartOverrides,
        persistCounterOverrides: persistCounterOverrides,
      ),
    );
  }

  /// Queries bidirectional live status from a physical printer and broadcasts it.
  Future<PrinterStatus> queryPrinterStatus(String printerId) async {
    final printer = await _printers.findById(printerId);
    if (printer == null) {
      throw StateError('Printer not found: $printerId');
    }

    final checkedAt = DateTime.now().toUtc();
    final transport = _transports.find(printer.transportType);
    final compiler = _compilers.find(printer.protocolId);
    if (transport == null) {
      return PrinterStatus(
        printerId: printer.id,
        state: PrinterHealthState.unknown,
        checkedAt: checkedAt,
        message: 'Transport "${printer.transportType}" not registered',
      );
    }

    final queryCmd = compiler?.buildStatusQueryCommand();
    try {
      if (queryCmd != null && compiler != null) {
        final raw = await transport.queryRawStatus(
          printer: printer,
          statusCommand: queryCmd,
        );
        final state = raw.isEmpty
            ? PrinterHealthState.ready
            : compiler.parseStatusResponse(raw);
        final status = PrinterStatus(
          printerId: printer.id,
          state: state,
          checkedAt: checkedAt,
          rawResponse: raw.map((b) => b.toRadixString(16).padLeft(2, '0')).join(' '),
        );
        _eventHub.broadcast(
          ServerEventMessage.printerStatusChanged,
          status.toJson(),
        );
        return status;
      } else {
        final probe = await transport.testConnection(printer: printer);
        final status = PrinterStatus(
          printerId: printer.id,
          state: probe.reachable
              ? PrinterHealthState.ready
              : PrinterHealthState.offline,
          checkedAt: checkedAt,
          message: probe.errorMessage,
        );
        _eventHub.broadcast(
          ServerEventMessage.printerStatusChanged,
          status.toJson(),
        );
        return status;
      }
    } on Object catch (err) {
      final status = PrinterStatus(
        printerId: printer.id,
        state: PrinterHealthState.offline,
        checkedAt: checkedAt,
        message: err.toString(),
      );
      _eventHub.broadcast(
        ServerEventMessage.printerStatusChanged,
        status.toJson(),
      );
      return status;
    }
  }

  Future<_ResolvedPrintTarget> _resolveTemplateAndPrinter(
    CreatePrintJobRequest request,
  ) async {
    final base =
        request.baseTemplateSnapshot ??
        await _baseTemplates.findById(request.baseTemplateId);
    if (base == null) {
      throw StateError('Base template not found: ${request.baseTemplateId}');
    }
    ProductVariant? variant = request.variantSnapshot;
    if (variant == null &&
        request.variantId != null &&
        request.variantId!.isNotEmpty) {
      variant = await _variants.findById(request.variantId!);
      if (variant == null) {
        throw StateError('Variant not found: ${request.variantId}');
      }
    }

    final effective = _inheritance.resolve(base, variant);
    final printerId = _inheritance.resolveTargetPrinterId(
      base: base,
      variant: variant,
      runtimePrinterIdOverride: request.runtimePrinterIdOverride,
    );

    PrinterProfile? printer;
    if (printerId != null) {
      printer = await _printers.findById(printerId);
    }
    if (printer == null && request.protocolOverride == KnownProtocols.pdf) {
      printer = PrinterProfile(
        id: 'virtual-pdf',
        name: 'PDF Çıktısı',
        model: 'Virtual PDF',
        protocolId: KnownProtocols.pdf,
        transportType: KnownTransports.download,
        host: '',
        dpi: 300,
        maxWidthUm: 210000,
        updatedAt: DateTime.now().toUtc(),
      );
    }
    if (printer == null) {
      throw StateError(
        'No printer assigned to template "${base.name}" and no runtime printer selected.',
      );
    }

    return _ResolvedPrintTarget(
      base: base,
      variant: variant,
      effective: effective,
      printer: printer,
    );
  }

  Future<_PlannedCounterSequence> _planCounterSequence({
    required String key,
    required _ResolvedPrintTarget resolved,
    required CreatePrintJobRequest request,
    required int copies,
  }) async {
    final safeCopies = copies < 1 ? 1 : copies;
    final scope = request.counterScopes[key] ?? CounterScope.variant;
    final scopeRef = _scopeRefId(scope, resolved.base.id, resolved.variant?.id);
    final existing = await _counters.findByScope(
      key: key,
      scope: scope,
      scopeRefId: scopeRef,
    );
    final baseCfg = resolved.base.counterDefaults[key];
    final fallbackCfg = baseCfg ?? const CounterConfig();
    final effectiveConfig = CounterConfig(
      startValue: fallbackCfg.startValue,
      step: baseCfg?.step ?? existing?.step ?? fallbackCfg.step,
      padWidth: baseCfg?.padWidth ?? existing?.padWidth ?? fallbackCfg.padWidth,
      prefix: baseCfg?.prefix ?? existing?.prefix ?? fallbackCfg.prefix,
      suffix: baseCfg?.suffix ?? existing?.suffix ?? fallbackCfg.suffix,
    );

    final hasStartOverride = request.counterStartOverrides.containsKey(key);
    final startValue = hasStartOverride
        ? request.counterStartOverrides[key]!
        : (existing != null
              ? existing.currentValue + effectiveConfig.step
              : effectiveConfig.startValue);

    final values = <int>[
      for (var i = 0; i < safeCopies; i++)
        startValue + i * effectiveConfig.step,
    ];
    final formatted = <String>[
      for (final v in values) effectiveConfig.formatValue(v),
    ];

    return _PlannedCounterSequence(
      key: key,
      scope: scope,
      scopeRefId: scopeRef,
      effectiveConfig: effectiveConfig,
      values: values,
      formattedValues: formatted,
      shouldPersist: !hasStartOverride || request.persistCounterOverrides,
    );
  }

  String? _scopeRefId(CounterScope scope, String baseId, String? variantId) {
    return switch (scope) {
      CounterScope.global => null,
      CounterScope.base => baseId,
      CounterScope.variant => variantId ?? baseId,
    };
  }

  void _broadcastJob(PrintJobRecord job) {
    _eventHub.broadcast(ServerEventMessage.printJobUpdated, job.toJson());
  }
}

class _PlannedCounterSequence {
  const _PlannedCounterSequence({
    required this.key,
    required this.scope,
    required this.scopeRefId,
    required this.effectiveConfig,
    required this.values,
    required this.formattedValues,
    required this.shouldPersist,
  });

  final String key;
  final CounterScope scope;
  final String? scopeRefId;
  final CounterConfig effectiveConfig;
  final List<int> values;
  final List<String> formattedValues;
  final bool shouldPersist;

  int get lastValue => values.last;

  String get rangeSummary => formattedValues.isEmpty
      ? ''
      : (formattedValues.length == 1
            ? formattedValues.first
            : '${formattedValues.first}..${formattedValues.last}');
}

class _ResolvedPrintTarget {
  const _ResolvedPrintTarget({
    required this.base,
    required this.variant,
    required this.effective,
    required this.printer,
  });

  final BaseTemplate base;
  final ProductVariant? variant;
  final EffectiveTemplate effective;
  final PrinterProfile printer;
}
