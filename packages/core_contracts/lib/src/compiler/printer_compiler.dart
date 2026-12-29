/// SOLID PrinterCompiler port, capabilities descriptor, and compiled payload.
library;

import 'dart:typed_data';
import 'package:mta_label_domain/mta_label_domain.dart';
import '../raster/raster_contracts.dart';

/// Declares native capabilities of a [PrinterCompiler] backend.
class PrinterCapabilities {
  const PrinterCapabilities({
    required this.protocolId,
    required this.displayName,
    required this.fileExtension,
    required this.mimeType,
    required this.nativeSymbologies,
    required this.supportsNativeUtf8Turkish,
    required this.supportsStatusQuery,
  });

  final String protocolId;
  final String displayName;
  final String fileExtension;
  final String mimeType;
  final Set<BarcodeSymbology> nativeSymbologies;
  final bool supportsNativeUtf8Turkish;
  final bool supportsStatusQuery;
}

/// Optional per-job compile overrides (e.g. pre-rasterized client fragments).
class CompileOptions {
  const CompileOptions({
    this.textRasterizer,
    this.imageRasterizer,
    this.preRasterizedElements = const {},
    this.overrideTextRenderMode,
  });

  final TextRasterizer? textRasterizer;
  final ImageRasterizer? imageRasterizer;

  /// Optional pre-rasterized 1-bit bitmaps keyed by `elementId` (supplied by
  /// Flutter client `dart:ui` when exact WYSIWYG script rendering is desired).
  final Map<String, MonochromeBitmap> preRasterizedElements;

  final TextRenderMode? overrideTextRenderMode;
}

/// Immutable output produced by any [PrinterCompiler].
class CompiledPrintPayload {
  const CompiledPrintPayload({
    required this.protocolId,
    required this.bytes,
    required this.mimeType,
    required this.fileExtension,
    this.warnings = const [],
  });

  final String protocolId;
  final Uint8List bytes;
  final String mimeType;
  final String fileExtension;
  final List<String> warnings;
}

/// Strategy interface implemented by every printer language compiler module.
abstract interface class PrinterCompiler {
  String get protocolId;
  PrinterCapabilities get capabilities;

  /// Compiles a flat [ResolvedLabel] IR for [printer] into wire-ready bytes.
  Future<CompiledPrintPayload> compile(
    ResolvedLabel label,
    PrinterProfile printer, {
    CompileOptions options = const CompileOptions(),
  });

  /// Optional raw command bytes for querying bidirectional printer status.
  Uint8List? buildStatusQueryCommand() => null;

  /// Parses raw status bytes returned by the printer into [PrinterHealthState].
  PrinterHealthState parseStatusResponse(Uint8List rawBytes) =>
      PrinterHealthState.unknown;
}
