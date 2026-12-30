/// Static Flutter Web (`build/web`) host with `.wasm`/`.mjs` MIME, no-cache
/// boot headers, COOP/COEP isolation headers, and extensionless SPA fallback.
library;

import 'dart:io';

import 'package:mime/mime.dart';
import 'package:path/path.dart' as p;
import 'package:shelf/shelf.dart';
import 'package:shelf_static/shelf_static.dart';

const Set<String> _noCacheEntryFiles = {
  '',
  'index.html',
  'flutter_bootstrap.js',
  'flutter_service_worker.js',
  'main.dart.js',
  'main.dart.mjs',
  'main.dart.wasm',
  'FontManifest.json',
  'AssetManifest.json',
  'AssetManifest.bin.json',
  'AssetManifest.bin',
  'version.json',
};

bool _shouldBypassCache(String reqPath) {
  final baseName = p.basename(reqPath);
  if (_noCacheEntryFiles.contains(baseName)) return true;
  final ext = p.extension(baseName).toLowerCase();
  // Tree-shaken MaterialIcons-Regular.otf changes on every build that adds an
  // icon; never let browsers serve stale font subsets.
  return ext == '.otf' || ext == '.ttf' || ext == '.woff' || ext == '.woff2';
}

/// Serves the Flutter Web bundle from [webDir] on the same origin as `/api/*`
/// and `/ws/*`, eliminating CORS and Chromium Private Network Access (PNA).
Handler createFlutterWebHandler(String webDir) {
  final dir = Directory(webDir);
  if (!dir.existsSync()) {
    return (Request request) => Response.notFound(
      'Flutter Web bundle not found at "$webDir". '
      'Build with: flutter build web --no-web-resources-cdn --pwa-strategy=none',
    );
  }

  final mimeResolver = MimeTypeResolver()
    ..addExtension('wasm', 'application/wasm')
    ..addExtension('mjs', 'text/javascript');

  final staticHandler = createStaticHandler(
    dir.path,
    defaultDocument: 'index.html',
    contentTypeResolver: mimeResolver,
  );

  final indexFile = File(p.join(dir.path, 'index.html'));

  Response decorateHeaders(Response response, String reqPath) {
    final extra = <String, String>{
      'cross-origin-opener-policy': 'same-origin',
      'cross-origin-embedder-policy': 'credentialless',
      if (_shouldBypassCache(reqPath))
        'cache-control': 'no-cache, no-store, must-revalidate',
    };
    return response.change(headers: extra);
  }

  return (Request request) async {
    final reqPath = request.url.path;
    final response = await staticHandler(request);
    if (response.statusCode != 404) {
      return decorateHeaders(response, reqPath);
    }

    // Extensionless navigation routes fall back to index.html; missing .wasm/.js
    // assets still return 404 so browsers never get strict MIME errors.
    final hasExtension = p.basename(reqPath).contains('.');
    if (!hasExtension &&
        !reqPath.startsWith('api/') &&
        !reqPath.startsWith('ws/') &&
        indexFile.existsSync()) {
      return decorateHeaders(
        Response.ok(
          indexFile.openRead(),
          headers: {'content-type': 'text/html; charset=utf-8'},
        ),
        'index.html',
      );
    }
    return response;
  };
}
