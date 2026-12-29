/// Modular Shelf REST API router for MTA-Label Print Server.
library;

import 'dart:convert';

import 'package:mta_api_contracts/mta_api_contracts.dart';
import 'package:mta_core_contracts/mta_core_contracts.dart';
import 'package:mta_label_domain/mta_label_domain.dart';
import 'package:shelf/shelf.dart';
import 'package:shelf_router/shelf_router.dart';

import '../bridge/event_hub.dart';
import '../bridge/print_queue_service.dart';

/// Creates the `/api/v1/...` [Router] backed strictly by SOLID port interfaces.
Router createServerApiRouter({
  required BaseTemplateRepository baseTemplates,
  required ProductVariantRepository variants,
  required PrinterRepository printers,
  required PrintJobRepository printJobs,
  required SerialCounterRepository counters,
  required PluginRegistry<PrinterCompiler> compilers,
  required PluginRegistry<PrinterTransport> transports,
  required PluginRegistry<DataSourceAdapter> dataSources,
  required PrintQueueService printQueue,
  required ServerEventHub eventHub,
  TemplateInheritanceResolver inheritanceResolver =
      const TemplateInheritanceResolver(),
}) {
  final router = Router();

  // --- Health & Capabilities ---
  router.get('/api/v1/health', (Request req) {
    return _jsonOk({
      'status': 'ok',
      'compilers': compilers.registeredIds,
      'transports': transports.registeredIds,
      'dataSources': dataSources.registeredIds,
      'wsClients': eventHub.connectedCount,
    });
  });

  // --- Printers ---
  router.get('/api/v1/printers', (Request req) async {
    final list = await printers.listAll();
    return _jsonOk({'items': list.map((p) => p.toJson()).toList()});
  });

  router.post('/api/v1/printers', (Request req) async {
    final body = await _readJsonMap(req);
    final profile = PrinterProfile.fromJson({
      ...body,
      'id': (body['id'] as String?)?.isNotEmpty == true
          ? body['id']
          : 'printer_${DateTime.now().microsecondsSinceEpoch}',
      'updatedAt': DateTime.now().toUtc().toIso8601String(),
    });
    final saved = await printers.upsert(profile);
    return _jsonOk(saved.toJson(), statusCode: 201);
  });

  router.put('/api/v1/printers/<id>', (Request req, String id) async {
    final body = await _readJsonMap(req);
    final profile = PrinterProfile.fromJson({
      ...body,
      'id': id,
      'updatedAt': DateTime.now().toUtc().toIso8601String(),
    });
    final saved = await printers.upsert(profile);
    return _jsonOk(saved.toJson());
  });

  router.delete('/api/v1/printers/<id>', (Request req, String id) async {
    await printers.deleteById(id);
    return _jsonOk({'deleted': id});
  });

  router.post('/api/v1/printers/<id>/test-connection', (
    Request req,
    String id,
  ) async {
    final printer = await printers.findById(id);
    if (printer == null) return _jsonError('Printer not found', 404);
    final transport = transports.find(printer.transportType);
    if (transport == null) {
      return _jsonError(
        'Transport "${printer.transportType}" not registered',
        400,
      );
    }
    final result = await transport.testConnection(printer: printer);
    return _jsonOk({
      'printerId': id,
      'reachable': result.reachable,
      'latencyMs': result.latencyMs,
      'errorMessage': result.errorMessage,
    });
  });

  router.post('/api/v1/printers/<id>/status', (Request req, String id) async {
    try {
      final status = await printQueue.queryPrinterStatus(id);
      return _jsonOk(status.toJson());
    } on StateError catch (err) {
      return _jsonError(err.message, 404);
    }
  });

  // --- Base Templates ---
  router.get('/api/v1/base-templates', (Request req) async {
    final list = await baseTemplates.listAll();
    return _jsonOk({'items': list.map((t) => t.toJson()).toList()});
  });

  router.get('/api/v1/base-templates/<id>', (Request req, String id) async {
    final item = await baseTemplates.findById(id);
    if (item == null) return _jsonError('Base template not found', 404);
    return _jsonOk(item.toJson());
  });

  router.post('/api/v1/base-templates', (Request req) async {
    final body = await _readJsonMap(req);
    final nowIso = DateTime.now().toUtc().toIso8601String();
    final template = BaseTemplate.fromJson({
      ...body,
      'id': (body['id'] as String?)?.isNotEmpty == true
          ? body['id']
          : 'base_${DateTime.now().microsecondsSinceEpoch}',
      'createdAt': (body['createdAt'] as String?) ?? nowIso,
      'updatedAt': nowIso,
    });
    final saved = await baseTemplates.upsert(template);
    eventHub.broadcast(ServerEventMessage.templateUpdated, {
      'baseTemplateId': saved.id,
      'version': saved.version,
    });
    return _jsonOk(saved.toJson(), statusCode: 201);
  });

  router.put('/api/v1/base-templates/<id>', (Request req, String id) async {
    final body = await _readJsonMap(req);
    final existing = await baseTemplates.findById(id);
    final nowIso = DateTime.now().toUtc().toIso8601String();
    final template = BaseTemplate.fromJson({
      ...body,
      'id': id,
      'version': (existing?.version ?? 0) + 1,
      'createdAt': existing?.createdAt.toUtc().toIso8601String() ?? nowIso,
      'updatedAt': nowIso,
    });
    final saved = await baseTemplates.upsert(template);
    eventHub.broadcast(ServerEventMessage.templateUpdated, {
      'baseTemplateId': saved.id,
      'version': saved.version,
    });
    return _jsonOk(saved.toJson());
  });

  router.delete('/api/v1/base-templates/<id>', (Request req, String id) async {
    await baseTemplates.deleteById(id);
    return _jsonOk({'deleted': id});
  });

  // --- Product Variants & Promote to Base ---
  router.get('/api/v1/variants', (Request req) async {
    final baseId = req.url.queryParameters['baseTemplateId'];
    final list = baseId != null && baseId.isNotEmpty
        ? await variants.listByBaseTemplate(baseId)
        : await variants.listAll();
    return _jsonOk({'items': list.map((v) => v.toJson()).toList()});
  });

  router.post('/api/v1/variants', (Request req) async {
    final body = await _readJsonMap(req);
    final nowIso = DateTime.now().toUtc().toIso8601String();
    final variant = ProductVariant.fromJson({
      ...body,
      'id': (body['id'] as String?)?.isNotEmpty == true
          ? body['id']
          : 'var_${DateTime.now().microsecondsSinceEpoch}',
      'createdAt': (body['createdAt'] as String?) ?? nowIso,
      'updatedAt': nowIso,
    });
    final saved = await variants.upsert(variant);
    return _jsonOk(saved.toJson(), statusCode: 201);
  });

  router.put('/api/v1/variants/<id>', (Request req, String id) async {
    final body = await _readJsonMap(req);
    final existing = await variants.findById(id);
    final nowIso = DateTime.now().toUtc().toIso8601String();
    final variant = ProductVariant.fromJson({
      ...body,
      'id': id,
      'version': (existing?.version ?? 0) + 1,
      'createdAt': existing?.createdAt.toUtc().toIso8601String() ?? nowIso,
      'updatedAt': nowIso,
    });
    final saved = await variants.upsert(variant);
    return _jsonOk(saved.toJson());
  });

  router.delete('/api/v1/variants/<id>', (Request req, String id) async {
    await variants.deleteById(id);
    return _jsonOk({'deleted': id});
  });

  router.post('/api/v1/variants/<id>/promote-to-base', (
    Request req,
    String id,
  ) async {
    final variant = await variants.findById(id);
    if (variant == null) return _jsonError('Variant not found', 404);
    final base = await baseTemplates.findById(variant.baseTemplateId);
    if (base == null) return _jsonError('Base template not found', 404);

    final dto = PromoteToBaseRequest.fromJson(await _readJsonMap(req));
    final PromotionResult result;
    if (dto.promoteAll) {
      result = inheritanceResolver.promoteAllToBase(
        base: base,
        variant: variant,
      );
    } else {
      if (dto.elementId == null || dto.elementId!.isEmpty) {
        return _jsonError(
          'elementId is required when promoteAll is false',
          400,
        );
      }
      result = inheritanceResolver.promoteSelectedToBase(
        base: base,
        variant: variant,
        elementId: dto.elementId!,
        propertyKey: dto.propertyKey,
      );
    }

    await baseTemplates.upsert(result.updatedBase);
    await variants.upsert(result.updatedVariant);

    // Prune now-redundant overrides from sibling variants cleanly.
    final siblings = await variants.listByBaseTemplate(base.id);
    for (final sibling in siblings) {
      if (sibling.id == variant.id) continue;
      final pruned = inheritanceResolver.pruneRedundantOverrides(
        base: result.updatedBase,
        sibling: sibling,
      );
      if (!identical(pruned, sibling)) {
        await variants.upsert(pruned);
      }
    }

    eventHub.broadcast(ServerEventMessage.templateUpdated, {
      'baseTemplateId': result.updatedBase.id,
      'version': result.updatedBase.version,
      'promotedFromVariantId': variant.id,
    });

    return _jsonOk({
      'baseTemplate': result.updatedBase.toJson(),
      'variant': result.updatedVariant.toJson(),
      'promotedElementIds': result.promotedElementIds.toList(),
      'promotedPropertyCount': result.promotedPropertyCount,
    });
  });

  // --- Print Jobs & Compile Preview ---
  router.post('/api/v1/print-jobs', (Request req) async {
    try {
      final dto = CreatePrintJobRequest.fromJson(await _readJsonMap(req));
      final job = await printQueue.enqueueAndPrint(dto);
      return _jsonOk(job.toJson(), statusCode: 201);
    } on StateError catch (err) {
      return _jsonError(err.message, 400);
    }
  });

  router.post('/api/v1/print-jobs/compile-preview', (Request req) async {
    try {
      final dto = CreatePrintJobRequest.fromJson(await _readJsonMap(req));
      final compiled = await printQueue.compilePreview(dto);
      return Response.ok(
        compiled.bytes,
        headers: {
          'content-type': compiled.mimeType,
          'x-mta-protocol': compiled.protocolId,
          'x-mta-extension': compiled.fileExtension,
          'content-disposition':
              'inline; filename="label.${compiled.fileExtension}"',
        },
      );
    } on StateError catch (err) {
      return _jsonError(err.message, 400);
    }
  });

  router.get('/api/v1/print-jobs', (Request req) async {
    final limit = int.tryParse(req.url.queryParameters['limit'] ?? '') ?? 100;
    final printerId = req.url.queryParameters['printerId'];
    final baseId = req.url.queryParameters['baseTemplateId'];
    final variantId = req.url.queryParameters['variantId'];
    final statusParam = req.url.queryParameters['status'];
    final status = statusParam != null && statusParam.isNotEmpty
        ? PrintJobStatus.fromName(statusParam)
        : null;

    final list = await printJobs.listRecent(
      limit: limit.clamp(1, 500),
      printerId: printerId,
      baseTemplateId: baseId,
      variantId: variantId,
      status: status,
    );
    return _jsonOk({'items': list.map((j) => j.toJson()).toList()});
  });

  router.post('/api/v1/print-jobs/<id>/reprint', (
    Request req,
    String id,
  ) async {
    final original = await printJobs.findById(id);
    if (original == null) return _jsonError('Print job not found', 404);
    final body = await _tryReadJsonMap(req);
    final runtimePrinterOverride =
        body['runtimePrinterIdOverride'] as String? ?? original.printerId;
    final copies = (body['copies'] as num?)?.toInt() ?? original.copies;

    final reprinted = await printQueue.enqueueAndPrint(
      CreatePrintJobRequest(
        baseTemplateId: original.baseTemplateId,
        variantId: original.variantId,
        runtimePrinterIdOverride: runtimePrinterOverride,
        copies: copies,
        runtimeData: original.resolvedDataSnapshot,
      ),
    );
    return _jsonOk(reprinted.toJson(), statusCode: 201);
  });

  // --- Serial Counters ---
  router.get('/api/v1/counters', (Request req) async {
    final list = await counters.listAll();
    return _jsonOk({'items': list.map((c) => c.toJson()).toList()});
  });

  router.post('/api/v1/counters', (Request req) async {
    final body = await _readJsonMap(req);
    final counter = SerialCounter.fromJson({
      ...body,
      'id': (body['id'] as String?)?.isNotEmpty == true
          ? body['id']
          : 'cnt_${DateTime.now().microsecondsSinceEpoch}',
      'updatedAt': DateTime.now().toUtc().toIso8601String(),
    });
    final saved = await counters.upsert(counter);
    return _jsonOk(saved.toJson(), statusCode: 201);
  });

  // --- Data Sources Preview ---
  router.post('/api/v1/data-sources/parse-preview', (Request req) async {
    final body = await _readJsonMap(req);
    final type = (body['sourceType'] as String?) ?? 'csv';
    final base64Bytes = body['base64Content'] as String?;
    if (base64Bytes == null) {
      return _jsonError('base64Content is required', 400);
    }
    final adapter = dataSources.find(type);
    if (adapter == null) {
      return _jsonError('Unsupported data source type: $type', 400);
    }
    final parsed = await adapter.parseBytes(
      base64Decode(base64Bytes),
      sheetName: body['sheetName'] as String?,
      maxRows: (body['maxRows'] as num?)?.toInt() ?? 200,
    );
    return _jsonOk({
      'columns': parsed.columns.map((c) => c.toJson()).toList(),
      'rows': parsed.rows,
    });
  });

  return router;
}

Future<Map<String, Object?>> _readJsonMap(Request req) async {
  final raw = await req.readAsString();
  if (raw.trim().isEmpty) return const {};
  final decoded = jsonDecode(raw);
  if (decoded is! Map) {
    throw const FormatException('Expected JSON object body');
  }
  return decoded.cast<String, Object?>();
}

Future<Map<String, Object?>> _tryReadJsonMap(Request req) async {
  try {
    return await _readJsonMap(req);
  } on Object {
    return const {};
  }
}

Response _jsonOk(Map<String, Object?> data, {int statusCode = 200}) => Response(
  statusCode,
  body: jsonEncode(data),
  headers: {'content-type': 'application/json; charset=utf-8'},
);

Response _jsonError(String message, int statusCode) => Response(
  statusCode,
  body: jsonEncode({'error': message}),
  headers: {'content-type': 'application/json; charset=utf-8'},
);
