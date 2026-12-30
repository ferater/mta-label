/// Composition Root assembling the self-hosted MTA-Label Print Server.
library;

import 'dart:typed_data';

import 'package:mta_compiler_easyplug/mta_compiler_easyplug.dart';
import 'package:mta_compiler_pdf/mta_compiler_pdf.dart';
import 'package:mta_compiler_tspl/mta_compiler_tspl.dart';
import 'package:mta_compiler_zpl/mta_compiler_zpl.dart';
import 'package:mta_core_contracts/mta_core_contracts.dart';
import 'package:mta_data_sources/mta_data_sources.dart';
import 'package:mta_label_domain/mta_label_domain.dart';
import 'package:mta_label_raster/mta_label_raster.dart';
import 'package:mta_server_db/mta_server_db.dart';
import 'package:mta_transport_tcp/mta_transport_tcp.dart';
import 'package:shelf/shelf.dart';
import 'package:shelf_web_socket/shelf_web_socket.dart';

import 'api/server_api.dart';
import 'auth/noop_auth_provider.dart';
import 'bridge/event_hub.dart';
import 'bridge/print_queue_service.dart';
import 'web/static_web_handler.dart';

/// Assembled server application exposing its Shelf [handler] and lifecycle.
class MtaPrintServerApp {
  MtaPrintServerApp._({
    required this.handler,
    required this.database,
    required this.eventHub,
    required this.compilers,
    required this.transports,
    required this.dataSources,
    required this.printQueue,
  });

  final Handler handler;
  final MtaServerDatabase database;
  final ServerEventHub eventHub;
  final PluginRegistry<PrinterCompiler> compilers;
  final PluginRegistry<PrinterTransport> transports;
  final PluginRegistry<DataSourceAdapter> dataSources;
  final PrintQueueService printQueue;

  /// Builds the full server Composition Root using default SOLID plugins.
  factory MtaPrintServerApp.create({
    required MtaServerDatabase database,
    String? webDistDir,
    Uint8List? defaultUnicodeTtfBytes,
    Uint8List? defaultBoldUnicodeTtfBytes,
    AuthProvider authProvider = const NoOpAuthProvider(),
    List<PrinterCompiler>? extraCompilers,
    List<PrinterTransport>? extraTransports,
    List<DataSourceAdapter>? extraDataSources,
  }) {
    final compilers = PluginRegistry<PrinterCompiler>()
      ..register(KnownProtocols.zpl, const ZplPrinterCompiler())
      ..register(KnownProtocols.tspl, const TsplPrinterCompiler())
      ..register(KnownProtocols.easyplug, const EasyPlugPrinterCompiler())
      ..register(
        KnownProtocols.pdf,
        PdfPrinterCompiler(unicodeTtfBytes: defaultUnicodeTtfBytes),
      );
    for (final c in extraCompilers ?? const <PrinterCompiler>[]) {
      compilers.register(c.protocolId, c);
    }

    final transports = PluginRegistry<PrinterTransport>()
      ..register(KnownTransports.tcp9100, const Tcp9100PrinterTransport());
    for (final t in extraTransports ?? const <PrinterTransport>[]) {
      transports.register(t.transportType, t);
    }

    final dataSources = PluginRegistry<DataSourceAdapter>()
      ..register('csv', const CsvDataSourceAdapter())
      ..register('xlsx', const ExcelDataSourceAdapter())
      ..register('json', const JsonDataSourceAdapter());
    for (final d in extraDataSources ?? const <DataSourceAdapter>[]) {
      dataSources.register(d.sourceType, d);
    }

    final eventHub = ServerEventHub();
    final textRasterizer = LibGfxTextRasterizer(
      defaultFontBytes: defaultUnicodeTtfBytes,
      defaultBoldFontBytes: defaultBoldUnicodeTtfBytes,
    );
    const imageRasterizer = DartImageRasterizer();

    final baseTemplates = DriftBaseTemplateRepository(database);
    final variants = DriftProductVariantRepository(database);
    final printers = DriftPrinterRepository(database);
    final printJobs = DriftPrintJobRepository(database);
    final counters = DriftSerialCounterRepository(database);

    final printQueue = PrintQueueService(
      baseTemplates: baseTemplates,
      variants: variants,
      printers: printers,
      printJobs: printJobs,
      counters: counters,
      compilers: compilers,
      transports: transports,
      eventHub: eventHub,
      textRasterizer: textRasterizer,
      imageRasterizer: imageRasterizer,
    );

    final apiRouter = createServerApiRouter(
      baseTemplates: baseTemplates,
      variants: variants,
      printers: printers,
      printJobs: printJobs,
      counters: counters,
      compilers: compilers,
      transports: transports,
      dataSources: dataSources,
      printQueue: printQueue,
      eventHub: eventHub,
    );

    final wsHandler = webSocketHandler((webSocket, _) {
      eventHub.attach(webSocket);
    });

    final webHandler = webDistDir != null
        ? createFlutterWebHandler(webDistDir)
        : (Request _) => Response.notFound('{"error":"Not Found"}');

    Future<Response> rootDispatch(Request req) async {
      if (req.url.path == 'ws/events') {
        return wsHandler(req);
      }
      if (req.url.path.startsWith('api/')) {
        return apiRouter.call(req);
      }
      return webHandler(req);
    }

    final handler = const Pipeline()
        .addMiddleware(_corsMiddleware())
        .addMiddleware(createAuthMiddleware(authProvider))
        .addHandler(rootDispatch);

    return MtaPrintServerApp._(
      handler: handler,
      database: database,
      eventHub: eventHub,
      compilers: compilers,
      transports: transports,
      dataSources: dataSources,
      printQueue: printQueue,
    );
  }

  Future<void> dispose() async {
    await eventHub.closeAll();
    await database.close();
  }
}

Middleware _corsMiddleware() {
  const headers = {
    'access-control-allow-origin': '*',
    'access-control-allow-methods': 'GET, POST, PUT, DELETE, OPTIONS',
    'access-control-allow-headers': 'Origin, Content-Type, Authorization',
  };
  return (Handler innerHandler) {
    return (Request request) async {
      if (request.method == 'OPTIONS') {
        return Response.ok('', headers: headers);
      }
      final response = await innerHandler(request);
      return response.change(headers: headers);
    };
  };
}
