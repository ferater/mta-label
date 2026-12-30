/// Typed REST & WebSocket client for communicating with `apps/print_server`.
library;

import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:mta_api_contracts/mta_api_contracts.dart';
import 'package:mta_label_domain/mta_label_domain.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

/// Response returned from `POST /api/v1/variants/:id/promote-to-base`.
class PromoteResponse {
  const PromoteResponse({
    required this.baseTemplate,
    required this.variant,
    required this.promotedPropertyCount,
  });

  final BaseTemplate baseTemplate;
  final ProductVariant variant;
  final int promotedPropertyCount;
}

/// Typed client for the self-hosted MTA-Label Print Server.
class PrintServerApiClient {
  PrintServerApiClient({required this.baseUrl, http.Client? client})
    : _http = client ?? http.Client();

  final String baseUrl;
  final http.Client _http;

  String get _cleanBase =>
      baseUrl.endsWith('/') ? baseUrl.substring(0, baseUrl.length - 1) : baseUrl;

  Uri _uri(String path, [Map<String, String>? query]) {
    final parsed = Uri.parse('$_cleanBase$path');
    return query == null ? parsed : parsed.replace(queryParameters: query);
  }

  /// Opens a live WebSocket stream to `WS /ws/events`.
  Stream<ServerEventMessage> connectEvents() {
    final httpUri = Uri.parse(_cleanBase);
    final wsScheme = httpUri.scheme == 'https' ? 'wss' : 'ws';
    final wsUri = httpUri.replace(scheme: wsScheme, path: '/ws/events');
    final channel = WebSocketChannel.connect(wsUri);
    return channel.stream.map((raw) {
      final map = (jsonDecode(raw.toString()) as Map).cast<String, Object?>();
      return ServerEventMessage.fromJson(map);
    });
  }

  Future<Map<String, Object?>> checkHealth() async {
    final res = await _http
        .get(_uri('/api/v1/health'))
        .timeout(const Duration(seconds: 3));
    return _decodeJson(res);
  }

  // --- Printers ---
  Future<List<PrinterProfile>> listPrinters() async {
    final data = _decodeJson(await _http.get(_uri('/api/v1/printers')));
    return (data['items'] as List)
        .map((e) => PrinterProfile.fromJson((e as Map).cast<String, Object?>()))
        .toList(growable: false);
  }

  Future<PrinterProfile> savePrinter(PrinterProfile printer) async {
    final res = await _http.put(
      _uri('/api/v1/printers/${printer.id}'),
      headers: {'content-type': 'application/json'},
      body: jsonEncode(printer.toJson()),
    );
    return PrinterProfile.fromJson(_decodeJson(res));
  }

  Future<void> deletePrinter(String id) async {
    final res = await _http.delete(_uri('/api/v1/printers/$id'));
    _decodeJson(res);
  }

  Future<Map<String, Object?>> testPrinterConnection(String id) async {
    final res = await _http.post(_uri('/api/v1/printers/$id/test-connection'));
    return _decodeJson(res);
  }

  Future<PrinterStatus> queryPrinterStatus(String id) async {
    final res = await _http.post(_uri('/api/v1/printers/$id/status'));
    return PrinterStatus.fromJson(_decodeJson(res));
  }

  // --- Base Templates ---
  Future<List<BaseTemplate>> listBaseTemplates() async {
    final data = _decodeJson(await _http.get(_uri('/api/v1/base-templates')));
    return (data['items'] as List)
        .map((e) => BaseTemplate.fromJson((e as Map).cast<String, Object?>()))
        .toList(growable: false);
  }

  Future<BaseTemplate> saveBaseTemplate(BaseTemplate template) async {
    final res = await _http.put(
      _uri('/api/v1/base-templates/${template.id}'),
      headers: {'content-type': 'application/json'},
      body: jsonEncode(template.toJson()),
    );
    return BaseTemplate.fromJson(_decodeJson(res));
  }

  Future<void> deleteBaseTemplate(String id) async {
    final res = await _http.delete(_uri('/api/v1/base-templates/$id'));
    _decodeJson(res);
  }

  // --- Product Variants ---
  Future<List<ProductVariant>> listVariants({String? baseTemplateId}) async {
    final res = await _http.get(
      _uri(
        '/api/v1/variants',
        baseTemplateId != null ? {'baseTemplateId': baseTemplateId} : null,
      ),
    );
    final data = _decodeJson(res);
    return (data['items'] as List)
        .map((e) => ProductVariant.fromJson((e as Map).cast<String, Object?>()))
        .toList(growable: false);
  }

  Future<ProductVariant> saveVariant(ProductVariant variant) async {
    final res = await _http.put(
      _uri('/api/v1/variants/${variant.id}'),
      headers: {'content-type': 'application/json'},
      body: jsonEncode(variant.toJson()),
    );
    return ProductVariant.fromJson(_decodeJson(res));
  }

  Future<void> deleteVariant(String id) async {
    final res = await _http.delete(_uri('/api/v1/variants/$id'));
    _decodeJson(res);
  }

  Future<PromoteResponse> promoteVariantToBase(
    String variantId,
    PromoteToBaseRequest request,
  ) async {
    final res = await _http.post(
      _uri('/api/v1/variants/$variantId/promote-to-base'),
      headers: {'content-type': 'application/json'},
      body: jsonEncode(request.toJson()),
    );
    final data = _decodeJson(res);
    return PromoteResponse(
      baseTemplate: BaseTemplate.fromJson(
        (data['baseTemplate'] as Map).cast<String, Object?>(),
      ),
      variant: ProductVariant.fromJson(
        (data['variant'] as Map).cast<String, Object?>(),
      ),
      promotedPropertyCount: (data['promotedPropertyCount'] as num).toInt(),
    );
  }

  // --- Print Jobs & History ---
  Future<PrintJobRecord> enqueuePrintJob(CreatePrintJobRequest request) async {
    final res = await _http.post(
      _uri('/api/v1/print-jobs'),
      headers: {'content-type': 'application/json'},
      body: jsonEncode(request.toJson()),
    );
    return PrintJobRecord.fromJson(_decodeJson(res));
  }

  Future<Uint8List> compilePreview(CreatePrintJobRequest request) async {
    final res = await _http.post(
      _uri('/api/v1/print-jobs/compile-preview'),
      headers: {'content-type': 'application/json'},
      body: jsonEncode(request.toJson()),
    );
    if (res.statusCode >= 400) {
      throw StateError('Compile preview failed (${res.statusCode}): ${res.body}');
    }
    return res.bodyBytes;
  }

  Future<List<PrintJobRecord>> listPrintJobs({
    int limit = 100,
    String? printerId,
    PrintJobStatus? status,
  }) async {
    final query = <String, String>{'limit': limit.toString()};
    if (printerId != null && printerId.isNotEmpty) {
      query['printerId'] = printerId;
    }
    if (status != null) {
      query['status'] = status.name;
    }
    final data = _decodeJson(await _http.get(_uri('/api/v1/print-jobs', query)));
    return (data['items'] as List)
        .map((e) => PrintJobRecord.fromJson((e as Map).cast<String, Object?>()))
        .toList(growable: false);
  }

  Future<PrintJobRecord> reprintJob(
    String jobId, {
    String? runtimePrinterIdOverride,
    int? copies,
    ReprintCounterMode counterMode = ReprintCounterMode.sameNumber,
  }) async {
    final dto = ReprintJobRequest(
      runtimePrinterIdOverride: runtimePrinterIdOverride,
      copies: copies,
      counterMode: counterMode,
    );
    final res = await _http.post(
      _uri('/api/v1/print-jobs/$jobId/reprint'),
      headers: {'content-type': 'application/json'},
      body: jsonEncode(dto.toJson()),
    );
    return PrintJobRecord.fromJson(_decodeJson(res));
  }

  // --- Serial Counters ---
  Future<List<SerialCounter>> listCounters() async {
    final data = _decodeJson(await _http.get(_uri('/api/v1/counters')));
    return (data['items'] as List)
        .map((e) => SerialCounter.fromJson((e as Map).cast<String, Object?>()))
        .toList(growable: false);
  }

  Map<String, Object?> _decodeJson(http.Response res) {
    final decoded = res.body.isEmpty
        ? <String, Object?>{}
        : (jsonDecode(res.body) as Map).cast<String, Object?>();
    if (res.statusCode >= 400) {
      throw StateError(
        (decoded['error'] as String?) ?? 'HTTP ${res.statusCode}',
      );
    }
    return decoded;
  }
}
