/// Self-hosted LAN Print Server & Flutter Web static host CLI entrypoint.
library;

import 'dart:io';
import 'dart:typed_data';

import 'package:mta_print_server/mta_print_server.dart';
import 'package:mta_server_db/mta_server_db.dart';
import 'package:shelf/shelf_io.dart' as shelf_io;

Future<void> main() async {
  final env = Platform.environment;
  final host = env['HOST'] ?? '0.0.0.0';
  final port = int.tryParse(env['PORT'] ?? '') ?? 8080;
  final dbPath = env['DB_PATH'] ?? './data/mta_label.db';
  final webDir = env['WEB_DIR'] ?? './web_dist';
  final fontBytes = _loadDefaultUnicodeTtf(env['FONT_PATH']);
  final boldFontBytes = _loadDefaultBoldUnicodeTtf(env['BOLD_FONT_PATH']);

  final db = MtaServerDatabase.openSqliteFile(dbPath);
  final app = MtaPrintServerApp.create(
    database: db,
    webDistDir: webDir,
    defaultUnicodeTtfBytes: fontBytes,
    defaultBoldUnicodeTtfBytes: boldFontBytes,
  );

  final server = await shelf_io.serve(app.handler, host, port);
  server.autoCompress = true;

  stdout.writeln(
    'MTA-Label Print Server listening on http://${server.address.host}:${server.port}',
  );
  stdout.writeln('SQLite WAL DB : $dbPath');
  stdout.writeln('Flutter Web   : $webDir');
  stdout.writeln('Compilers     : ${app.compilers.registeredIds.join(', ')}');
  stdout.writeln(
    'Unicode TTF   : ${fontBytes != null ? 'loaded (${fontBytes.length} bytes)' : 'fallback mode'}'
    '${boldFontBytes != null ? ' + Bold (${boldFontBytes.length} bytes)' : ''}',
  );

  ProcessSignal.sigint.watch().listen((_) async {
    stdout.writeln('\nShutting down MTA-Label Print Server...');
    await server.close(force: false);
    await app.dispose();
    exit(0);
  });
}

Uint8List? _loadDefaultUnicodeTtf(String? explicitPath) {
  final candidates = <String>[
    if (explicitPath != null && explicitPath.isNotEmpty) explicitPath,
    r'C:\Windows\Fonts\arial.ttf',
    '/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf',
    '/usr/share/fonts/truetype/liberation/LiberationSans-Regular.ttf',
    '/System/Library/Fonts/Supplemental/Arial.ttf',
  ];
  for (final path in candidates) {
    final file = File(path);
    if (file.existsSync()) {
      return file.readAsBytesSync();
    }
  }
  return null;
}

Uint8List? _loadDefaultBoldUnicodeTtf(String? explicitPath) {
  final candidates = <String>[
    if (explicitPath != null && explicitPath.isNotEmpty) explicitPath,
    r'C:\Windows\Fonts\arialbd.ttf',
    '/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf',
    '/usr/share/fonts/truetype/liberation/LiberationSans-Bold.ttf',
    '/System/Library/Fonts/Supplemental/Arial Bold.ttf',
  ];
  for (final path in candidates) {
    final file = File(path);
    if (file.existsSync()) {
      return file.readAsBytesSync();
    }
  }
  return null;
}
