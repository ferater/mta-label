/// Immutable Intermediate Representation (IR) consumed by all printer compilers.
library;

import '../model/label_element.dart';
import '../model/media_spec.dart';
import '../units/micrometer.dart';

/// Flat, immutable, fully data-bound label ready for any [PrinterCompiler].
class ResolvedLabel {
  ResolvedLabel({
    required this.media,
    required List<ResolvedElement> elements,
    this.copies = 1,
    this.templateName = '',
    this.variantSku = '',
  }) : elements = List<ResolvedElement>.unmodifiable(elements);

  final MediaSpec media;
  final List<ResolvedElement> elements;
  final int copies;
  final String templateName;
  final String variantSku;
}

/// Sealed resolved element hierarchy (no placeholders, no overrides remaining).
sealed class ResolvedElement {
  const ResolvedElement({
    required this.id,
    required this.xUm,
    required this.yUm,
    required this.widthUm,
    required this.heightUm,
    required this.rotation,
    double? rotationDegrees,
  }) : _rotationDegrees = rotationDegrees;

  final String id;
  final int xUm;
  final int yUm;
  final int widthUm;
  final int heightUm;
  final LabelRotation rotation;
  final double? _rotationDegrees;

  double get rotationDegrees => LabelRotation.normalizeDegrees(
    _rotationDegrees ?? rotation.degrees.toDouble(),
  );

  bool get isOrthogonalRotation =>
      LabelRotation.isOrthogonalDegrees(rotationDegrees);
}

final class ResolvedText extends ResolvedElement {
  const ResolvedText({
    required super.id,
    required super.xUm,
    required super.yUm,
    required super.widthUm,
    required super.heightUm,
    required super.rotation,
    super.rotationDegrees,
    required this.text,
    required this.fontFamily,
    required this.fontSizePt,
    required this.bold,
    required this.italic,
    required this.alignment,
    required this.wordWrap,
    required this.maxLines,
    required this.invertColors,
  });

  final String text;
  final String fontFamily;
  final double fontSizePt;
  final bool bold;
  final bool italic;
  final TextAlignment alignment;
  final bool wordWrap;
  final int maxLines;
  final bool invertColors;
}

final class ResolvedBarcode extends ResolvedElement {
  const ResolvedBarcode({
    required super.id,
    required super.xUm,
    required super.yUm,
    required super.widthUm,
    required super.heightUm,
    required super.rotation,
    super.rotationDegrees,
    required this.symbology,
    required this.data,
    required this.showHumanReadable,
    this.humanReadableFontSizePt,
    this.humanReadableBold = false,
    this.humanReadableAlignment = TextAlignment.center,
    required this.moduleWidthDots,
    required this.qrErrorCorrection,
  });

  final BarcodeSymbology symbology;
  final String data;
  final bool showHumanReadable;
  final double? humanReadableFontSizePt;
  final bool humanReadableBold;
  final TextAlignment humanReadableAlignment;
  final int moduleWidthDots;
  final QrErrorCorrection qrErrorCorrection;

  /// True when the user explicitly customized HRI typography so compilers render
  /// crisp native barcode bars + exact styled HRI text underneath.
  bool get hasCustomHumanReadableStyle =>
      humanReadableFontSizePt != null || humanReadableBold;
}

final class ResolvedShape extends ResolvedElement {
  const ResolvedShape({
    required super.id,
    required super.xUm,
    required super.yUm,
    required super.widthUm,
    required super.heightUm,
    required super.rotation,
    super.rotationDegrees,
    required this.shapeKind,
    required this.strokeWidthUm,
    required this.filled,
    required this.cornerRadiusUm,
  });

  final ShapeKind shapeKind;
  final int strokeWidthUm;
  final bool filled;
  final int cornerRadiusUm;
}

final class ResolvedImage extends ResolvedElement {
  const ResolvedImage({
    required super.id,
    required super.xUm,
    required super.yUm,
    required super.widthUm,
    required super.heightUm,
    required super.rotation,
    super.rotationDegrees,
    required this.assetId,
    required this.base64Data,
    required this.ditheringMode,
    required this.threshold,
  });

  final String assetId;
  final String base64Data;
  final ImageDitheringMode ditheringMode;
  final int threshold;
}

final class ResolvedTable extends ResolvedElement {
  const ResolvedTable({
    required super.id,
    required super.xUm,
    required super.yUm,
    required super.widthUm,
    required super.heightUm,
    required super.rotation,
    super.rotationDegrees,
    required this.rows,
    required this.columns,
    required this.cellData,
    required this.borderWidthUm,
    required this.fontFamily,
    required this.fontSizePt,
  });

  final int rows;
  final int columns;
  final List<List<String>> cellData;
  final int borderWidthUm;
  final String fontFamily;
  final double fontSizePt;
}
