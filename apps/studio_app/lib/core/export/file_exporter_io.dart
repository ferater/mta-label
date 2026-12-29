import 'dart:io';
import 'dart:typed_data';

Future<String> exportCompiledFile({
  required Uint8List bytes,
  required String filename,
  required String mimeType,
}) async {
  final dir = Directory.systemTemp;
  final sep = Platform.pathSeparator;
  final path = '${dir.path}$sep$filename';
  final file = File(path);
  await file.writeAsBytes(bytes, flush: true);
  return file.path;
}
