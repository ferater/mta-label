/// Central Riverpod state providers and hybrid client/server repository sync.
library;

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mta_api_contracts/mta_api_contracts.dart';
import 'package:mta_compiler_easyplug/mta_compiler_easyplug.dart';
import 'package:mta_compiler_pdf/mta_compiler_pdf.dart';
import 'package:mta_compiler_tspl/mta_compiler_tspl.dart';
import 'package:mta_compiler_zpl/mta_compiler_zpl.dart';
import 'package:mta_core_contracts/mta_core_contracts.dart';
import 'package:mta_data_sources/mta_data_sources.dart';
import 'package:mta_label_domain/mta_label_domain.dart';
import 'package:mta_label_raster/mta_label_raster.dart';

import '../core/clipboard/internal_clipboard.dart';
import '../core/export/file_exporter.dart';
import '../core/network/server_api_client.dart';
import '../core/printing/direct_tcp.dart';

/// Default server base URL: same-origin on Web, `http://127.0.0.1:8080` natively.
String defaultServerBaseUrl() {
  if (kIsWeb) {
    return Uri.base.origin;
  }
  return 'http://127.0.0.1:8080';
}

final serverUrlProvider = StateProvider<String>((ref) => defaultServerBaseUrl());

final serverConnectedProvider = StateProvider<bool>((ref) => false);

final apiClientProvider = Provider<PrintServerApiClient>((ref) {
  return PrintServerApiClient(baseUrl: ref.watch(serverUrlProvider));
});

final elementClipboardProvider = Provider<InternalElementClipboard>(
  (ref) => InternalElementClipboard(),
);

/// Shared pure-Dart compiler registry used for offline/hybrid client export & direct TCP.
final localCompilerRegistryProvider = Provider<PluginRegistry<PrinterCompiler>>((
  ref,
) {
  return PluginRegistry<PrinterCompiler>()
    ..register(KnownProtocols.zpl, const ZplPrinterCompiler())
    ..register(KnownProtocols.tspl, const TsplPrinterCompiler())
    ..register(KnownProtocols.easyplug, const EasyPlugPrinterCompiler())
    ..register(KnownProtocols.pdf, const PdfPrinterCompiler());
});

final dataSourceRegistryProvider = Provider<PluginRegistry<DataSourceAdapter>>((
  ref,
) {
  return PluginRegistry<DataSourceAdapter>()
    ..register('csv', const CsvDataSourceAdapter())
    ..register('xlsx', const ExcelDataSourceAdapter())
    ..register('json', const JsonDataSourceAdapter());
});

/// Workspace state synchronized with Central Self-Hosted Server (or working
/// locally in memory if the user hasn't connected a server yet).
class WorkspaceDataState {
  const WorkspaceDataState({
    required this.printers,
    required this.baseTemplates,
    required this.variants,
    required this.printJobs,
    required this.printerStatuses,
    this.counters = const [],
    this.isLoading = false,
    this.errorMessage,
  });

  final List<PrinterProfile> printers;
  final List<BaseTemplate> baseTemplates;
  final List<ProductVariant> variants;
  final List<PrintJobRecord> printJobs;
  final Map<String, PrinterStatus> printerStatuses;
  final List<SerialCounter> counters;
  final bool isLoading;
  final String? errorMessage;

  WorkspaceDataState copyWith({
    List<PrinterProfile>? printers,
    List<BaseTemplate>? baseTemplates,
    List<ProductVariant>? variants,
    List<PrintJobRecord>? printJobs,
    Map<String, PrinterStatus>? printerStatuses,
    List<SerialCounter>? counters,
    bool? isLoading,
    String? errorMessage,
    bool clearError = false,
  }) {
    return WorkspaceDataState(
      printers: printers ?? this.printers,
      baseTemplates: baseTemplates ?? this.baseTemplates,
      variants: variants ?? this.variants,
      printJobs: printJobs ?? this.printJobs,
      printerStatuses: printerStatuses ?? this.printerStatuses,
      counters: counters ?? this.counters,
      isLoading: isLoading ?? this.isLoading,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

class WorkspaceController extends StateNotifier<WorkspaceDataState> {
  WorkspaceController(this._ref) : super(_seedInitialState()) {
    refreshAll();
  }

  final Ref _ref;
  static const _inheritance = TemplateInheritanceResolver();
  static const _variables = VariableEngine();
  StreamSubscription<ServerEventMessage>? _wsSub;
  Timer? _wsReconnectTimer;
  bool _disposed = false;

  PrintServerApiClient get _api => _ref.read(apiClientProvider);

  @override
  void dispose() {
    _disposed = true;
    _wsReconnectTimer?.cancel();
    _wsSub?.cancel();
    super.dispose();
  }

  void _connectLiveWebSocket() {
    if (_disposed) return;
    _wsReconnectTimer?.cancel();
    _wsSub?.cancel();
    try {
      _wsSub = _api.connectEvents().listen(
        _handleServerEvent,
        onError: (_) => _scheduleWsReconnect(),
        onDone: _scheduleWsReconnect,
        cancelOnError: true,
      );
    } on Object {
      _scheduleWsReconnect();
    }
  }

  void _scheduleWsReconnect() {
    if (_disposed || !_ref.read(serverConnectedProvider)) return;
    _wsReconnectTimer?.cancel();
    _wsReconnectTimer = Timer(const Duration(seconds: 5), _connectLiveWebSocket);
  }

  /// Pure, idempotent upsert by [PrintJobRecord.id] so concurrent WebSocket
  /// events and HTTP responses never create duplicate rows in Print History.
  @visibleForTesting
  static List<PrintJobRecord> upsertPrintJob(
    List<PrintJobRecord> current,
    PrintJobRecord job,
  ) {
    final idx = current.indexWhere((j) => j.id == job.id);
    if (idx == -1) {
      return [job, ...current];
    }
    return [
      for (var i = 0; i < current.length; i++)
        if (i == idx) job else current[i],
    ];
  }

  void _handleServerEvent(ServerEventMessage event) {
    if (_disposed) return;
    switch (event.type) {
      case ServerEventMessage.printerStatusChanged:
        final status = PrinterStatus.fromJson(event.payload);
        state = state.copyWith(
          printerStatuses: {...state.printerStatuses, status.printerId: status},
        );
      case ServerEventMessage.printJobUpdated:
        final job = PrintJobRecord.fromJson(event.payload);
        state = state.copyWith(
          printJobs: upsertPrintJob(state.printJobs, job),
        );
        if (job.status == PrintJobStatus.completed) {
          unawaited(_refreshCountersOnly());
        }
      case ServerEventMessage.templateUpdated:
        unawaited(_refreshTemplatesOnly());
    }
  }

  Future<void> _refreshCountersOnly() async {
    try {
      final list = await _api.listCounters();
      if (_disposed) return;
      state = state.copyWith(counters: list);
    } on Object {
      // Non-fatal background refresh error
    }
  }

  Future<void> _refreshTemplatesOnly() async {
    try {
      final results = await Future.wait([
        _api.listBaseTemplates(),
        _api.listVariants(),
      ]);
      if (_disposed) return;
      state = state.copyWith(
        baseTemplates: results[0] as List<BaseTemplate>,
        variants: results[1] as List<ProductVariant>,
      );
    } on Object {
      // Non-fatal background refresh error
    }
  }

  Future<void> refreshAll() async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      await _api.checkHealth();
      final results = await Future.wait([
        _api.listPrinters(),
        _api.listBaseTemplates(),
        _api.listVariants(),
        _api.listPrintJobs(limit: 100),
        _api.listCounters(),
      ]);
      _ref.read(serverConnectedProvider.notifier).state = true;
      state = state.copyWith(
        printers: results[0] as List<PrinterProfile>,
        baseTemplates: results[1] as List<BaseTemplate>,
        variants: results[2] as List<ProductVariant>,
        printJobs: results[3] as List<PrintJobRecord>,
        counters: results[4] as List<SerialCounter>,
        isLoading: false,
      );
      _connectLiveWebSocket();
    } on Object {
      // Server unreachable: stay usable in offline/local hybrid mode!
      _ref.read(serverConnectedProvider.notifier).state = false;
      state = state.copyWith(isLoading: false);
    }
  }

  Future<void> savePrinter(PrinterProfile printer) async {
    PrinterProfile saved = printer;
    if (_ref.read(serverConnectedProvider)) {
      saved = await _api.savePrinter(printer);
    }
    final next = [
      for (final p in state.printers)
        if (p.id == saved.id) saved else p,
      if (state.printers.every((p) => p.id != saved.id)) saved,
    ];
    state = state.copyWith(printers: next);
  }

  Future<void> deletePrinter(String id) async {
    if (_ref.read(serverConnectedProvider)) {
      await _api.deletePrinter(id);
    }
    state = state.copyWith(
      printers: state.printers.where((p) => p.id != id).toList(growable: false),
    );
  }

  Future<String> testPrinterConnection(PrinterProfile printer) async {
    if (_ref.read(serverConnectedProvider)) {
      final res = await _api.testPrinterConnection(printer.id);
      final reachable = res['reachable'] == true;
      final latency = res['latencyMs'];
      return reachable
          ? 'Bağlantı başarılı (${latency}ms)'
          : 'Erişilemedi: ${res['errorMessage'] ?? 'Zaman aşımı'}';
    }
    return 'Merkezi sunucu bağlı değil (yerel çevrimdışı mod).';
  }

  Future<void> queryPrinterStatus(String printerId) async {
    if (!_ref.read(serverConnectedProvider)) return;
    final status = await _api.queryPrinterStatus(printerId);
    state = state.copyWith(
      printerStatuses: {...state.printerStatuses, printerId: status},
    );
  }

  Future<BaseTemplate> saveBaseTemplate(BaseTemplate template) async {
    BaseTemplate saved = template;
    if (_ref.read(serverConnectedProvider)) {
      saved = await _api.saveBaseTemplate(template);
    }
    final next = [
      for (final t in state.baseTemplates)
        if (t.id == saved.id) saved else t,
      if (state.baseTemplates.every((t) => t.id != saved.id)) saved,
    ];
    state = state.copyWith(baseTemplates: next);
    return saved;
  }

  Future<void> deleteBaseTemplate(String id) async {
    if (_ref.read(serverConnectedProvider)) {
      await _api.deleteBaseTemplate(id);
    }
    state = state.copyWith(
      baseTemplates: state.baseTemplates
          .where((t) => t.id != id)
          .toList(growable: false),
      variants: state.variants
          .where((v) => v.baseTemplateId != id)
          .toList(growable: false),
    );
  }

  Future<ProductVariant> saveVariant(ProductVariant variant) async {
    ProductVariant saved = variant;
    if (_ref.read(serverConnectedProvider)) {
      saved = await _api.saveVariant(variant);
    }
    final next = [
      for (final v in state.variants)
        if (v.id == saved.id) saved else v,
      if (state.variants.every((v) => v.id != saved.id)) saved,
    ];
    state = state.copyWith(variants: next);
    return saved;
  }

  Future<void> deleteVariant(String id) async {
    if (_ref.read(serverConnectedProvider)) {
      await _api.deleteVariant(id);
    }
    state = state.copyWith(
      variants: state.variants.where((v) => v.id != id).toList(growable: false),
    );
  }

  Future<int> promoteVariantToBase({
    required BaseTemplate base,
    required ProductVariant variant,
    required bool promoteAll,
    String? elementId,
    String? propertyKey,
  }) async {
    if (_ref.read(serverConnectedProvider)) {
      final res = await _api.promoteVariantToBase(
        variant.id,
        PromoteToBaseRequest(
          promoteAll: promoteAll,
          elementId: elementId,
          propertyKey: propertyKey,
        ),
      );
      await refreshAll();
      return res.promotedPropertyCount;
    }

    // Offline local fallback using the EXACT SAME pure-Dart inheritance engine!
    final result = promoteAll
        ? _inheritance.promoteAllToBase(base: base, variant: variant)
        : _inheritance.promoteSelectedToBase(
            base: base,
            variant: variant,
            elementId: elementId!,
            propertyKey: propertyKey,
          );
    await saveBaseTemplate(result.updatedBase);
    await saveVariant(result.updatedVariant);
    return result.promotedPropertyCount;
  }

  /// Hybrid print: uses Central Server Print Bridge if connected, else direct
  /// TCP 9100 on Desktop/Android, else downloads compiled file on Web.
  Future<String> executePrint({
    required BaseTemplate base,
    ProductVariant? variant,
    required PrinterProfile targetPrinter,
    required int copies,
    Map<String, String> runtimeData = const {},
    Map<String, CounterScope> counterScopes = const {},
    Map<String, int> counterStartOverrides = const {},
    bool persistCounterOverrides = true,
    bool useUnsavedSnapshots = false,
    bool forceDirectTcp = false,
    bool exportAsFileOnly = false,
    String? protocolOverride,
    LabelRotation? printOrientationOverride,
  }) async {
    final protocol = protocolOverride ?? targetPrinter.protocolId;
    final request = CreatePrintJobRequest(
      baseTemplateId: base.id,
      variantId: variant?.id,
      baseTemplateSnapshot: useUnsavedSnapshots ? base : null,
      variantSnapshot: useUnsavedSnapshots ? variant : null,
      runtimePrinterIdOverride: targetPrinter.id,
      protocolOverride: protocol,
      printOrientationOverride: printOrientationOverride,
      copies: copies,
      runtimeData: runtimeData,
      counterScopes: counterScopes,
      counterStartOverrides: counterStartOverrides,
      persistCounterOverrides: persistCounterOverrides,
    );

    if (exportAsFileOnly) {
      final bytes = _ref.read(serverConnectedProvider)
          ? await _api.compilePreview(request)
          : (await _compileLocally(
              base: base,
              variant: variant,
              printer: targetPrinter,
              protocol: protocol,
              copies: copies,
              runtimeData: runtimeData,
              counterStartOverrides: counterStartOverrides,
              printOrientationOverride: printOrientationOverride,
            )).bytes;
      final ext = _ref
          .read(localCompilerRegistryProvider)
          .getRequired(protocol)
          .capabilities
          .fileExtension;
      final mime = _ref
          .read(localCompilerRegistryProvider)
          .getRequired(protocol)
          .capabilities
          .mimeType;
      final saved = await exportCompiledFile(
        bytes: bytes,
        filename: '${variant?.sku ?? base.id}.$ext',
        mimeType: mime,
      );
      return 'Dosya dışa aktarıldı: $saved';
    }

    if (!forceDirectTcp && _ref.read(serverConnectedProvider)) {
      final job = await _api.enqueuePrintJob(request);
      state = state.copyWith(printJobs: upsertPrintJob(state.printJobs, job));
      if (job.status == PrintJobStatus.completed) {
        unawaited(_refreshCountersOnly());
        final range = job.counterRangeUsed != null
            ? ' (${job.counterRangeUsed})'
            : '';
        return '${targetPrinter.name} yazıcısına $copies adet gönderildi$range.';
      }
      return 'Yazdırma hatası: ${job.errorMessage ?? job.status.name}';
    }

    // Direct TCP 9100 fallback on Desktop/Android
    final compiled = await _compileLocally(
      base: base,
      variant: variant,
      printer: targetPrinter,
      protocol: protocol,
      copies: copies,
      runtimeData: runtimeData,
      counterStartOverrides: counterStartOverrides,
      printOrientationOverride: printOrientationOverride,
    );

    if (supportsDirectTcp9100 && targetPrinter.host.isNotEmpty) {
      await sendDirectTcp9100(printer: targetPrinter, payload: compiled.bytes);
      final localJob = PrintJobRecord(
        id: 'local_${DateTime.now().microsecondsSinceEpoch}',
        baseTemplateId: base.id,
        variantId: variant?.id,
        printerId: targetPrinter.id,
        printerNameSnapshot: '${targetPrinter.name} (Direkt TCP)',
        protocolUsed: protocol,
        copies: copies,
        status: PrintJobStatus.completed,
        resolvedDataSnapshot: runtimeData,
        createdAt: DateTime.now().toUtc(),
        completedAt: DateTime.now().toUtc(),
      );
      state = state.copyWith(
        printJobs: upsertPrintJob(state.printJobs, localJob),
      );
      return 'Direkt TCP 9100 ile ${targetPrinter.host}:${targetPrinter.port} adresine gönderildi.';
    }

    // Web offline hybrid fallback -> download compiled file
    final outName = await exportCompiledFile(
      bytes: compiled.bytes,
      filename: '${variant?.sku ?? base.id}.${compiled.fileExtension}',
      mimeType: compiled.mimeType,
    );
    return 'Sunucu bağlı değil — çıktı indirildi: $outName';
  }

  Future<CompiledPrintPayload> _compileLocally({
    required BaseTemplate base,
    ProductVariant? variant,
    required PrinterProfile printer,
    required String protocol,
    required int copies,
    required Map<String, String> runtimeData,
    Map<String, int> counterStartOverrides = const {},
    LabelRotation? printOrientationOverride,
  }) {
    final effective = _inheritance.resolve(base, variant);
    final counterKeys = _variables.extractCounterKeys(
      effective.elements,
      printableOnly: true,
      computedFields: base.computedFields,
    );
    final counterValues = <String, String>{
      for (final key in counterKeys)
        key: (base.counterDefaults[key] ?? const CounterConfig()).formatValue(
          counterStartOverrides[key] ??
              (base.counterDefaults[key] ?? const CounterConfig()).startValue,
        ),
    };
    final ir = orientResolvedLabel(
      _variables.buildResolvedLabel(
        effective: effective,
        runtimeData: runtimeData,
        counterValues: counterValues,
        copies: copies,
      ),
      overrideOrientation: printOrientationOverride,
    );
    final compiler = _ref.read(localCompilerRegistryProvider).getRequired(protocol);
    return compiler.compile(
      ir,
      printer,
      options: CompileOptions(
        textRasterizer: LibGfxTextRasterizer(),
        imageRasterizer: const DartImageRasterizer(),
      ),
    );
  }

  Future<String> reprintHistoryJob(
    PrintJobRecord job, {
    String? overridePrinterId,
    int? copies,
    ReprintCounterMode counterMode = ReprintCounterMode.sameNumber,
  }) async {
    if (_ref.read(serverConnectedProvider)) {
      final res = await _api.reprintJob(
        job.id,
        runtimePrinterIdOverride: overridePrinterId,
        copies: copies,
        counterMode: counterMode,
      );
      state = state.copyWith(printJobs: upsertPrintJob(state.printJobs, res));
      if (res.status == PrintJobStatus.completed) {
        unawaited(_refreshCountersOnly());
        final range = res.counterRangeUsed != null
            ? ' (${res.counterRangeUsed})'
            : '';
        return 'Yeniden yazdırma tamamlandı — ${res.printerNameSnapshot}$range.';
      }
      return 'Yeniden yazdırma hatası: ${res.errorMessage ?? res.status.name}';
    }
    return 'Yeniden yazdırma için merkezi sunucuya bağlanın.';
  }

  static WorkspaceDataState _seedInitialState() {
    final now = DateTime.now().toUtc();
    final alx = PrinterProfile.alx924Preset(
      id: 'printer-alx924',
      name: 'Novexx ALX 924 (Hat 1)',
      host: '192.168.1.40',
      updatedAt: now,
    );
    final ga = PrinterProfile.gainschaGa2408tPreset(
      id: 'printer-ga2408t',
      name: 'Gainscha GA-2408T (Masaüstü)',
      host: '192.168.1.41',
      updatedAt: now,
    );
    final base = BaseTemplate(
      id: 'base-koli-100x50',
      name: 'Standart Koli Etiketi (100×50 mm)',
      description: 'Genel ürün kolisi temel şablonu',
      defaultPrinterId: alx.id,
      media: const MediaSpec(widthUm: 100000, heightUm: 50000, gapUm: 3000),
      elements: const {
        'el-border': ShapeElement(
          id: 'el-border',
          name: 'Çerçeve',
          xUm: 2000,
          yUm: 2000,
          widthUm: 96000,
          heightUm: 46000,
          shapeKind: ShapeKind.rectangle,
          strokeWidthUm: 400,
        ),
        'el-title': TextElement(
          id: 'el-title',
          name: 'Ürün Başlığı',
          xUm: 5000,
          yUm: 5000,
          widthUm: 65000,
          heightUm: 10000,
          text: '{{product_name}}',
          fontSizePt: 14,
          bold: true,
        ),
        'el-meta': TextElement(
          id: 'el-meta',
          name: 'SKT & Parti',
          xUm: 5000,
          yUm: 15000,
          widthUm: 65000,
          heightUm: 7000,
          text: 'SKT: {{date+90d:dd.MM.yyyy}}  |  Lot: {{lot}}',
          fontSizePt: 9,
        ),
        'el-barcode': BarcodeElement(
          id: 'el-barcode',
          name: 'GS1-128 Barkod',
          xUm: 5000,
          yUm: 25000,
          widthUm: 68000,
          heightUm: 20000,
          symbology: BarcodeSymbology.gs1128,
          data: '(01){{gtin}}(10){{lot}}(21){{counter:serial}}',
        ),
        'el-qr': BarcodeElement(
          id: 'el-qr',
          name: 'Ürün QR',
          xUm: 77000,
          yUm: 5000,
          widthUm: 18000,
          heightUm: 18000,
          symbology: BarcodeSymbology.qrCode,
          data: 'SKU:{{sku}}',
          showHumanReadable: false,
          moduleWidthDots: 4,
        ),
      },
      elementOrder: const [
        'el-border',
        'el-title',
        'el-meta',
        'el-barcode',
        'el-qr',
      ],
      createdAt: now,
      updatedAt: now,
    );

    final varA = ProductVariant(
      id: 'var-urun-a',
      baseTemplateId: base.id,
      sku: 'URN-001',
      name: 'Çiğ Köfte 500g',
      fieldValues: const {
        'sku': 'URN-001',
        'product_name': 'Çiğ Köfte 500g',
        'gtin': '08690000000012',
        'lot': 'L2612A',
      },
      createdAt: now,
      updatedAt: now,
    );

    final varB = ProductVariant(
      id: 'var-urun-b',
      baseTemplateId: base.id,
      sku: 'URN-002',
      name: 'Şekerpare 250g',
      fieldValues: const {
        'sku': 'URN-002',
        'product_name': 'Şekerpare 250g',
        'gtin': '08690000000029',
        'lot': 'L2612B',
      },
      overrides: const {
        'el-title': {ElementPropertyKeys.fontSizePt: 12.0},
      },
      createdAt: now,
      updatedAt: now,
    );

    return WorkspaceDataState(
      printers: [alx, ga],
      baseTemplates: [base],
      variants: [varA, varB],
      printJobs: const [],
      printerStatuses: const {},
    );
  }
}

final workspaceProvider =
    StateNotifierProvider<WorkspaceController, WorkspaceDataState>(
      (ref) => WorkspaceController(ref),
    );
