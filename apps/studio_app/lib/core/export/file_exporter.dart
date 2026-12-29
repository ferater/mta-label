/// Conditional WasmGC-safe file download/export helper (no deprecated dart:html).
library;

import 'dart:typed_data';

import 'file_exporter_stub.dart'
    if (dart.library.js_interop) 'file_exporter_web.dart'
    if (dart.library.io) 'file_exporter_io.dart'
    as impl;

/// Exports compiled PDF / ZPL / TSPL / EasyPlug bytes as a downloadable/saved file.
Future<String> exportCompiledFile({
  required Uint8List bytes,
  required String filename,
  required String mimeType,
}) => impl.exportCompiledFile(
  bytes: bytes,
  filename: filename,
  mimeType: mimeType,
);
