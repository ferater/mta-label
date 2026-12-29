/// Sealed immutable label element hierarchy and property-level override codec.
library;

import '../units/micrometer.dart';

/// Text alignment inside a text element's bounding box.
enum TextAlignment {
  left,
  center,
  right;

  static TextAlignment fromName(String value) {
    return TextAlignment.values.firstWhere(
      (e) => e.name == value,
      orElse: () => TextAlignment.left,
    );
  }
}

/// Supported 1D and 2D barcode symbologies.
enum BarcodeSymbology {
  code128,
  gs1128,
  ean13,
  qrCode,
  dataMatrix,
  pdf417,
  code39,
  itf;

  static BarcodeSymbology fromName(String value) {
    return BarcodeSymbology.values.firstWhere(
      (e) => e.name == value,
      orElse: () => BarcodeSymbology.code128,
    );
  }

  /// Whether this symbology is a 2D matrix code.
  bool get is2D =>
      this == BarcodeSymbology.qrCode ||
      this == BarcodeSymbology.dataMatrix ||
      this == BarcodeSymbology.pdf417;
}

/// QR error correction level.
enum QrErrorCorrection {
  low('L'),
  medium('M'),
  quartile('Q'),
  high('H');

  const QrErrorCorrection(this.code);
  final String code;

  static QrErrorCorrection fromName(String value) {
    return QrErrorCorrection.values.firstWhere(
      (e) => e.name == value || e.code == value.toUpperCase(),
      orElse: () => QrErrorCorrection.medium,
    );
  }
}

/// Geometric vector shape variants.
enum ShapeKind {
  rectangle,
  line,
  ellipse;

  static ShapeKind fromName(String value) {
    return ShapeKind.values.firstWhere(
      (e) => e.name == value,
      orElse: () => ShapeKind.rectangle,
    );
  }
}

/// 1-bit conversion mode for raster images.
enum ImageDitheringMode {
  floydSteinberg,
  threshold;

  static ImageDitheringMode fromName(String value) {
    return ImageDitheringMode.values.firstWhere(
      (e) => e.name == value,
      orElse: () => ImageDitheringMode.floydSteinberg,
    );
  }
}

/// Canonical property keys used in sparse override maps.
abstract final class ElementPropertyKeys {
  static const String name = 'name';
  static const String xUm = 'xUm';
  static const String yUm = 'yUm';
  static const String widthUm = 'widthUm';
  static const String heightUm = 'heightUm';
  static const String rotation = 'rotation';
  static const String visible = 'visible';
  static const String locked = 'locked';
  static const String printable = 'printable';
  static const String promptAtPrint = 'promptAtPrint';

  // Text
  static const String text = 'text';
  static const String fontFamily = 'fontFamily';
  static const String fontSizePt = 'fontSizePt';
  static const String bold = 'bold';
  static const String italic = 'italic';
  static const String alignment = 'alignment';
  static const String wordWrap = 'wordWrap';
  static const String maxLines = 'maxLines';
  static const String invertColors = 'invertColors';

  // Barcode
  static const String symbology = 'symbology';
  static const String data = 'data';
  static const String showHumanReadable = 'showHumanReadable';
  static const String humanReadableFontSizePt = 'humanReadableFontSizePt';
  static const String humanReadableBold = 'humanReadableBold';
  static const String humanReadableAlignment = 'humanReadableAlignment';
  static const String moduleWidthDots = 'moduleWidthDots';
  static const String qrErrorCorrection = 'qrErrorCorrection';

  // Shape
  static const String shapeKind = 'shapeKind';
  static const String strokeWidthUm = 'strokeWidthUm';
  static const String filled = 'filled';
  static const String cornerRadiusUm = 'cornerRadiusUm';

  // Image
  static const String assetId = 'assetId';
  static const String base64Data = 'base64Data';
  static const String ditheringMode = 'ditheringMode';
  static const String threshold = 'threshold';

  // Table
  static const String rows = 'rows';
  static const String columns = 'columns';
  static const String cellData = 'cellData';
  static const String borderWidthUm = 'borderWidthUm';
}

/// Immutable base class for every designable element on a label.
sealed class LabelElement {
  const LabelElement({
    required this.id,
    required this.name,
    required this.xUm,
    required this.yUm,
    required this.widthUm,
    required this.heightUm,
    this.rotation = LabelRotation.deg0,
    double? rotationDegrees,
    this.visible = true,
    this.locked = false,
    this.printable = true,
    this.promptAtPrint = false,
  }) : _rotationDegrees = rotationDegrees;

  /// Stable immutable UUID shared across Base and Product Variants.
  final String id;
  final String name;
  final int xUm;
  final int yUm;
  final int widthUm;
  final int heightUm;
  final LabelRotation rotation;
  final double? _rotationDegrees;
  final bool visible;
  final bool locked;

  /// Whether this element is included in compiled printer output.
  /// When false, the element stays visible in the 2D designer as a reference
  /// guide but is omitted from all thermal & PDF print outputs.
  final bool printable;

  /// Whether placeholders (`{{var}}` / `{{counter:...}}`) inside this element
  /// should prompt the operator for runtime confirmation/editing at print time.
  final bool promptAtPrint;

  /// Continuous clockwise rotation angle in `[0.0, 360.0)` degrees.
  double get rotationDegrees => LabelRotation.normalizeDegrees(
    _rotationDegrees ?? rotation.degrees.toDouble(),
  );

  /// Whether this element is at a standard orthogonal thermal angle.
  bool get isOrthogonalRotation =>
      LabelRotation.isOrthogonalDegrees(rotationDegrees);

  /// Discriminator string (`text`, `barcode`, `shape`, `image`, `table`).
  String get typeId;

  /// Returns a flat property map for sparse override diffing.
  Map<String, Object?> toPropertyMap();

  /// Returns a new [LabelElement] with [overrides] applied immutably.
  LabelElement applyPropertyOverrides(Map<String, Object?> overrides);

  /// Serializes to JSON including `id` and `type`.
  Map<String, Object?> toJson() => {
    'id': id,
    'type': typeId,
    ...toPropertyMap(),
  };

  /// Deserializes any concrete [LabelElement] from JSON.
  factory LabelElement.fromJson(Map<String, Object?> json) {
    final type = json['type'] as String;
    return switch (type) {
      'text' => TextElement.fromJson(json),
      'barcode' => BarcodeElement.fromJson(json),
      'shape' => ShapeElement.fromJson(json),
      'image' => ImageElement.fromJson(json),
      'table' => TableElement.fromJson(json),
      _ => throw FormatException('Unknown LabelElement type: $type'),
    };
  }
}

/// Immutable text element supporting placeholders (`{{field}}`, `{{counter:k}}`).
final class TextElement extends LabelElement {
  const TextElement({
    required super.id,
    required super.name,
    required super.xUm,
    required super.yUm,
    required super.widthUm,
    required super.heightUm,
    required this.text,
    this.fontFamily = 'DejaVuSans',
    this.fontSizePt = 10.0,
    this.bold = false,
    this.italic = false,
    this.alignment = TextAlignment.left,
    this.wordWrap = true,
    this.maxLines = 4,
    this.invertColors = false,
    super.rotation,
    super.rotationDegrees,
    super.visible,
    super.locked,
    super.printable,
    super.promptAtPrint,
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

  @override
  String get typeId => 'text';

  @override
  Map<String, Object?> toPropertyMap() => {
    ElementPropertyKeys.name: name,
    ElementPropertyKeys.xUm: xUm,
    ElementPropertyKeys.yUm: yUm,
    ElementPropertyKeys.widthUm: widthUm,
    ElementPropertyKeys.heightUm: heightUm,
    ElementPropertyKeys.rotation: rotationDegrees,
    ElementPropertyKeys.visible: visible,
    ElementPropertyKeys.locked: locked,
    ElementPropertyKeys.printable: printable,
    ElementPropertyKeys.promptAtPrint: promptAtPrint,
    ElementPropertyKeys.text: text,
    ElementPropertyKeys.fontFamily: fontFamily,
    ElementPropertyKeys.fontSizePt: fontSizePt,
    ElementPropertyKeys.bold: bold,
    ElementPropertyKeys.italic: italic,
    ElementPropertyKeys.alignment: alignment.name,
    ElementPropertyKeys.wordWrap: wordWrap,
    ElementPropertyKeys.maxLines: maxLines,
    ElementPropertyKeys.invertColors: invertColors,
  };

  @override
  TextElement applyPropertyOverrides(Map<String, Object?> overrides) {
    if (overrides.isEmpty) return this;
    final nextDeg = _rotationDeg(overrides, rotationDegrees);
    return TextElement(
      id: id,
      name: _str(overrides, ElementPropertyKeys.name, name),
      xUm: _int(overrides, ElementPropertyKeys.xUm, xUm),
      yUm: _int(overrides, ElementPropertyKeys.yUm, yUm),
      widthUm: _int(overrides, ElementPropertyKeys.widthUm, widthUm),
      heightUm: _int(overrides, ElementPropertyKeys.heightUm, heightUm),
      rotation: LabelRotation.nearestOrthogonal(nextDeg),
      rotationDegrees: nextDeg,
      visible: _bool(overrides, ElementPropertyKeys.visible, visible),
      locked: _bool(overrides, ElementPropertyKeys.locked, locked),
      printable: _bool(overrides, ElementPropertyKeys.printable, printable),
      promptAtPrint: _bool(
        overrides,
        ElementPropertyKeys.promptAtPrint,
        promptAtPrint,
      ),
      text: _str(overrides, ElementPropertyKeys.text, text),
      fontFamily: _str(overrides, ElementPropertyKeys.fontFamily, fontFamily),
      fontSizePt: _dbl(overrides, ElementPropertyKeys.fontSizePt, fontSizePt),
      bold: _bool(overrides, ElementPropertyKeys.bold, bold),
      italic: _bool(overrides, ElementPropertyKeys.italic, italic),
      alignment: overrides.containsKey(ElementPropertyKeys.alignment)
          ? TextAlignment.fromName(
              overrides[ElementPropertyKeys.alignment].toString(),
            )
          : alignment,
      wordWrap: _bool(overrides, ElementPropertyKeys.wordWrap, wordWrap),
      maxLines: _int(overrides, ElementPropertyKeys.maxLines, maxLines),
      invertColors: _bool(
        overrides,
        ElementPropertyKeys.invertColors,
        invertColors,
      ),
    );
  }

  factory TextElement.fromJson(Map<String, Object?> json) {
    final deg = LabelRotation.normalizeDegrees(
      (json['rotation'] as num?)?.toDouble() ?? 0.0,
    );
    return TextElement(
      id: json['id'] as String,
      name: (json['name'] as String?) ?? 'Metin',
      xUm: (json['xUm'] as num).toInt(),
      yUm: (json['yUm'] as num).toInt(),
      widthUm: (json['widthUm'] as num).toInt(),
      heightUm: (json['heightUm'] as num).toInt(),
      rotation: LabelRotation.nearestOrthogonal(deg),
      rotationDegrees: deg,
      visible: (json['visible'] as bool?) ?? true,
      locked: (json['locked'] as bool?) ?? false,
      printable: (json['printable'] as bool?) ?? true,
      promptAtPrint: (json['promptAtPrint'] as bool?) ?? false,
      text: (json['text'] as String?) ?? '',
      fontFamily: (json['fontFamily'] as String?) ?? 'DejaVuSans',
      fontSizePt: (json['fontSizePt'] as num?)?.toDouble() ?? 10.0,
      bold: (json['bold'] as bool?) ?? false,
      italic: (json['italic'] as bool?) ?? false,
      alignment: TextAlignment.fromName((json['alignment'] as String?) ?? 'left'),
      wordWrap: (json['wordWrap'] as bool?) ?? true,
      maxLines: (json['maxLines'] as num?)?.toInt() ?? 4,
      invertColors: (json['invertColors'] as bool?) ?? false,
    );
  }
}

/// Immutable 1D/2D barcode element.
final class BarcodeElement extends LabelElement {
  const BarcodeElement({
    required super.id,
    required super.name,
    required super.xUm,
    required super.yUm,
    required super.widthUm,
    required super.heightUm,
    required this.symbology,
    required this.data,
    this.showHumanReadable = true,
    this.humanReadableFontSizePt,
    this.humanReadableBold = false,
    this.humanReadableAlignment = TextAlignment.center,
    this.moduleWidthDots = 2,
    this.qrErrorCorrection = QrErrorCorrection.medium,
    super.rotation,
    super.visible,
    super.locked,
    super.printable,
    super.promptAtPrint,
  });

  final BarcodeSymbology symbology;
  final String data;
  final bool showHumanReadable;

  /// Optional explicit HRI font size in points (`pt`). When null, printers use
  /// their default native HRI size (previewed at ~8 pt on canvas).
  final double? humanReadableFontSizePt;
  final bool humanReadableBold;
  final TextAlignment humanReadableAlignment;
  final int moduleWidthDots;
  final QrErrorCorrection qrErrorCorrection;

  @override
  String get typeId => 'barcode';

  @override
  Map<String, Object?> toPropertyMap() => {
    ElementPropertyKeys.name: name,
    ElementPropertyKeys.xUm: xUm,
    ElementPropertyKeys.yUm: yUm,
    ElementPropertyKeys.widthUm: widthUm,
    ElementPropertyKeys.heightUm: heightUm,
    ElementPropertyKeys.rotation: rotation.degrees,
    ElementPropertyKeys.visible: visible,
    ElementPropertyKeys.locked: locked,
    ElementPropertyKeys.printable: printable,
    ElementPropertyKeys.promptAtPrint: promptAtPrint,
    ElementPropertyKeys.symbology: symbology.name,
    ElementPropertyKeys.data: data,
    ElementPropertyKeys.showHumanReadable: showHumanReadable,
    ElementPropertyKeys.humanReadableFontSizePt: humanReadableFontSizePt,
    ElementPropertyKeys.humanReadableBold: humanReadableBold,
    ElementPropertyKeys.humanReadableAlignment: humanReadableAlignment.name,
    ElementPropertyKeys.moduleWidthDots: moduleWidthDots,
    ElementPropertyKeys.qrErrorCorrection: qrErrorCorrection.name,
  };

  @override
  BarcodeElement applyPropertyOverrides(Map<String, Object?> overrides) {
    if (overrides.isEmpty) return this;
    final hasHriPt = overrides.containsKey(
      ElementPropertyKeys.humanReadableFontSizePt,
    );
    final rawHriPt = overrides[ElementPropertyKeys.humanReadableFontSizePt];
    final nextHriPt = hasHriPt
        ? (rawHriPt is num ? rawHriPt.toDouble() : null)
        : humanReadableFontSizePt;
    return BarcodeElement(
      id: id,
      name: _str(overrides, ElementPropertyKeys.name, name),
      xUm: _int(overrides, ElementPropertyKeys.xUm, xUm),
      yUm: _int(overrides, ElementPropertyKeys.yUm, yUm),
      widthUm: _int(overrides, ElementPropertyKeys.widthUm, widthUm),
      heightUm: _int(overrides, ElementPropertyKeys.heightUm, heightUm),
      rotation: _rotation(overrides, rotation),
      visible: _bool(overrides, ElementPropertyKeys.visible, visible),
      locked: _bool(overrides, ElementPropertyKeys.locked, locked),
      printable: _bool(overrides, ElementPropertyKeys.printable, printable),
      promptAtPrint: _bool(
        overrides,
        ElementPropertyKeys.promptAtPrint,
        promptAtPrint,
      ),
      symbology: overrides.containsKey(ElementPropertyKeys.symbology)
          ? BarcodeSymbology.fromName(
              overrides[ElementPropertyKeys.symbology].toString(),
            )
          : symbology,
      data: _str(overrides, ElementPropertyKeys.data, data),
      showHumanReadable: _bool(
        overrides,
        ElementPropertyKeys.showHumanReadable,
        showHumanReadable,
      ),
      humanReadableFontSizePt: nextHriPt,
      humanReadableBold: _bool(
        overrides,
        ElementPropertyKeys.humanReadableBold,
        humanReadableBold,
      ),
      humanReadableAlignment:
          overrides.containsKey(ElementPropertyKeys.humanReadableAlignment)
          ? TextAlignment.fromName(
              overrides[ElementPropertyKeys.humanReadableAlignment].toString(),
            )
          : humanReadableAlignment,
      moduleWidthDots: _int(
        overrides,
        ElementPropertyKeys.moduleWidthDots,
        moduleWidthDots,
      ),
      qrErrorCorrection:
          overrides.containsKey(ElementPropertyKeys.qrErrorCorrection)
          ? QrErrorCorrection.fromName(
              overrides[ElementPropertyKeys.qrErrorCorrection].toString(),
            )
          : qrErrorCorrection,
    );
  }

  factory BarcodeElement.fromJson(Map<String, Object?> json) {
    return BarcodeElement(
      id: json['id'] as String,
      name: (json['name'] as String?) ?? 'Barkod',
      xUm: (json['xUm'] as num).toInt(),
      yUm: (json['yUm'] as num).toInt(),
      widthUm: (json['widthUm'] as num).toInt(),
      heightUm: (json['heightUm'] as num).toInt(),
      rotation: LabelRotation.fromDegrees((json['rotation'] as num?)?.toInt() ?? 0),
      visible: (json['visible'] as bool?) ?? true,
      locked: (json['locked'] as bool?) ?? false,
      printable: (json['printable'] as bool?) ?? true,
      promptAtPrint: (json['promptAtPrint'] as bool?) ?? false,
      symbology: BarcodeSymbology.fromName(
        (json['symbology'] as String?) ?? 'code128',
      ),
      data: (json['data'] as String?) ?? '',
      showHumanReadable: (json['showHumanReadable'] as bool?) ?? true,
      humanReadableFontSizePt:
          (json['humanReadableFontSizePt'] as num?)?.toDouble(),
      humanReadableBold: (json['humanReadableBold'] as bool?) ?? false,
      humanReadableAlignment: TextAlignment.fromName(
        (json['humanReadableAlignment'] as String?) ?? 'center',
      ),
      moduleWidthDots: (json['moduleWidthDots'] as num?)?.toInt() ?? 2,
      qrErrorCorrection: QrErrorCorrection.fromName(
        (json['qrErrorCorrection'] as String?) ?? 'medium',
      ),
    );
  }
}

/// Immutable geometric shape element (rectangle, line, ellipse).
final class ShapeElement extends LabelElement {
  const ShapeElement({
    required super.id,
    required super.name,
    required super.xUm,
    required super.yUm,
    required super.widthUm,
    required super.heightUm,
    required this.shapeKind,
    this.strokeWidthUm = 400,
    this.filled = false,
    this.cornerRadiusUm = 0,
    super.rotation,
    super.rotationDegrees,
    super.visible,
    super.locked,
    super.printable,
    super.promptAtPrint,
  });

  final ShapeKind shapeKind;
  final int strokeWidthUm;
  final bool filled;
  final int cornerRadiusUm;

  @override
  String get typeId => 'shape';

  @override
  Map<String, Object?> toPropertyMap() => {
    ElementPropertyKeys.name: name,
    ElementPropertyKeys.xUm: xUm,
    ElementPropertyKeys.yUm: yUm,
    ElementPropertyKeys.widthUm: widthUm,
    ElementPropertyKeys.heightUm: heightUm,
    ElementPropertyKeys.rotation: rotationDegrees,
    ElementPropertyKeys.visible: visible,
    ElementPropertyKeys.locked: locked,
    ElementPropertyKeys.printable: printable,
    ElementPropertyKeys.promptAtPrint: promptAtPrint,
    ElementPropertyKeys.shapeKind: shapeKind.name,
    ElementPropertyKeys.strokeWidthUm: strokeWidthUm,
    ElementPropertyKeys.filled: filled,
    ElementPropertyKeys.cornerRadiusUm: cornerRadiusUm,
  };

  @override
  ShapeElement applyPropertyOverrides(Map<String, Object?> overrides) {
    if (overrides.isEmpty) return this;
    final nextDeg = _rotationDeg(overrides, rotationDegrees);
    return ShapeElement(
      id: id,
      name: _str(overrides, ElementPropertyKeys.name, name),
      xUm: _int(overrides, ElementPropertyKeys.xUm, xUm),
      yUm: _int(overrides, ElementPropertyKeys.yUm, yUm),
      widthUm: _int(overrides, ElementPropertyKeys.widthUm, widthUm),
      heightUm: _int(overrides, ElementPropertyKeys.heightUm, heightUm),
      rotation: LabelRotation.nearestOrthogonal(nextDeg),
      rotationDegrees: nextDeg,
      visible: _bool(overrides, ElementPropertyKeys.visible, visible),
      locked: _bool(overrides, ElementPropertyKeys.locked, locked),
      printable: _bool(overrides, ElementPropertyKeys.printable, printable),
      promptAtPrint: _bool(
        overrides,
        ElementPropertyKeys.promptAtPrint,
        promptAtPrint,
      ),
      shapeKind: overrides.containsKey(ElementPropertyKeys.shapeKind)
          ? ShapeKind.fromName(
              overrides[ElementPropertyKeys.shapeKind].toString(),
            )
          : shapeKind,
      strokeWidthUm: _int(
        overrides,
        ElementPropertyKeys.strokeWidthUm,
        strokeWidthUm,
      ),
      filled: _bool(overrides, ElementPropertyKeys.filled, filled),
      cornerRadiusUm: _int(
        overrides,
        ElementPropertyKeys.cornerRadiusUm,
        cornerRadiusUm,
      ),
    );
  }

  factory ShapeElement.fromJson(Map<String, Object?> json) {
    final deg = LabelRotation.normalizeDegrees(
      (json['rotation'] as num?)?.toDouble() ?? 0.0,
    );
    return ShapeElement(
      id: json['id'] as String,
      name: (json['name'] as String?) ?? 'Şekil',
      xUm: (json['xUm'] as num).toInt(),
      yUm: (json['yUm'] as num).toInt(),
      widthUm: (json['widthUm'] as num).toInt(),
      heightUm: (json['heightUm'] as num).toInt(),
      rotation: LabelRotation.nearestOrthogonal(deg),
      rotationDegrees: deg,
      visible: (json['visible'] as bool?) ?? true,
      locked: (json['locked'] as bool?) ?? false,
      printable: (json['printable'] as bool?) ?? true,
      promptAtPrint: (json['promptAtPrint'] as bool?) ?? false,
      shapeKind: ShapeKind.fromName(
        (json['shapeKind'] as String?) ?? 'rectangle',
      ),
      strokeWidthUm: (json['strokeWidthUm'] as num?)?.toInt() ?? 400,
      filled: (json['filled'] as bool?) ?? false,
      cornerRadiusUm: (json['cornerRadiusUm'] as num?)?.toInt() ?? 0,
    );
  }
}

/// Immutable raster image / logo element.
final class ImageElement extends LabelElement {
  const ImageElement({
    required super.id,
    required super.name,
    required super.xUm,
    required super.yUm,
    required super.widthUm,
    required super.heightUm,
    this.assetId = '',
    this.base64Data = '',
    this.ditheringMode = ImageDitheringMode.floydSteinberg,
    this.threshold = 128,
    super.rotation,
    super.rotationDegrees,
    super.visible,
    super.locked,
    super.printable,
    super.promptAtPrint,
  });

  final String assetId;
  final String base64Data;
  final ImageDitheringMode ditheringMode;
  final int threshold;

  @override
  String get typeId => 'image';

  @override
  Map<String, Object?> toPropertyMap() => {
    ElementPropertyKeys.name: name,
    ElementPropertyKeys.xUm: xUm,
    ElementPropertyKeys.yUm: yUm,
    ElementPropertyKeys.widthUm: widthUm,
    ElementPropertyKeys.heightUm: heightUm,
    ElementPropertyKeys.rotation: rotationDegrees,
    ElementPropertyKeys.visible: visible,
    ElementPropertyKeys.locked: locked,
    ElementPropertyKeys.printable: printable,
    ElementPropertyKeys.promptAtPrint: promptAtPrint,
    ElementPropertyKeys.assetId: assetId,
    ElementPropertyKeys.base64Data: base64Data,
    ElementPropertyKeys.ditheringMode: ditheringMode.name,
    ElementPropertyKeys.threshold: threshold,
  };

  @override
  ImageElement applyPropertyOverrides(Map<String, Object?> overrides) {
    if (overrides.isEmpty) return this;
    final nextDeg = _rotationDeg(overrides, rotationDegrees);
    return ImageElement(
      id: id,
      name: _str(overrides, ElementPropertyKeys.name, name),
      xUm: _int(overrides, ElementPropertyKeys.xUm, xUm),
      yUm: _int(overrides, ElementPropertyKeys.yUm, yUm),
      widthUm: _int(overrides, ElementPropertyKeys.widthUm, widthUm),
      heightUm: _int(overrides, ElementPropertyKeys.heightUm, heightUm),
      rotation: LabelRotation.nearestOrthogonal(nextDeg),
      rotationDegrees: nextDeg,
      visible: _bool(overrides, ElementPropertyKeys.visible, visible),
      locked: _bool(overrides, ElementPropertyKeys.locked, locked),
      printable: _bool(overrides, ElementPropertyKeys.printable, printable),
      promptAtPrint: _bool(
        overrides,
        ElementPropertyKeys.promptAtPrint,
        promptAtPrint,
      ),
      assetId: _str(overrides, ElementPropertyKeys.assetId, assetId),
      base64Data: _str(overrides, ElementPropertyKeys.base64Data, base64Data),
      ditheringMode: overrides.containsKey(ElementPropertyKeys.ditheringMode)
          ? ImageDitheringMode.fromName(
              overrides[ElementPropertyKeys.ditheringMode].toString(),
            )
          : ditheringMode,
      threshold: _int(overrides, ElementPropertyKeys.threshold, threshold),
    );
  }

  factory ImageElement.fromJson(Map<String, Object?> json) {
    final deg = LabelRotation.normalizeDegrees(
      (json['rotation'] as num?)?.toDouble() ?? 0.0,
    );
    return ImageElement(
      id: json['id'] as String,
      name: (json['name'] as String?) ?? 'Görsel',
      xUm: (json['xUm'] as num).toInt(),
      yUm: (json['yUm'] as num).toInt(),
      widthUm: (json['widthUm'] as num).toInt(),
      heightUm: (json['heightUm'] as num).toInt(),
      rotation: LabelRotation.nearestOrthogonal(deg),
      rotationDegrees: deg,
      visible: (json['visible'] as bool?) ?? true,
      locked: (json['locked'] as bool?) ?? false,
      printable: (json['printable'] as bool?) ?? true,
      promptAtPrint: (json['promptAtPrint'] as bool?) ?? false,
      assetId: (json['assetId'] as String?) ?? '',
      base64Data: (json['base64Data'] as String?) ?? '',
      ditheringMode: ImageDitheringMode.fromName(
        (json['ditheringMode'] as String?) ?? 'floydSteinberg',
      ),
      threshold: (json['threshold'] as num?)?.toInt() ?? 128,
    );
  }
}

/// Immutable grid table element with dynamic placeholder support per cell.
final class TableElement extends LabelElement {
  const TableElement({
    required super.id,
    required super.name,
    required super.xUm,
    required super.yUm,
    required super.widthUm,
    required super.heightUm,
    required this.rows,
    required this.columns,
    required this.cellData,
    this.borderWidthUm = 300,
    this.fontFamily = 'DejaVuSans',
    this.fontSizePt = 8.0,
    super.rotation,
    super.rotationDegrees,
    super.visible,
    super.locked,
    super.printable,
    super.promptAtPrint,
  });

  final int rows;
  final int columns;
  final List<List<String>> cellData;
  final int borderWidthUm;
  final String fontFamily;
  final double fontSizePt;

  @override
  String get typeId => 'table';

  @override
  Map<String, Object?> toPropertyMap() => {
    ElementPropertyKeys.name: name,
    ElementPropertyKeys.xUm: xUm,
    ElementPropertyKeys.yUm: yUm,
    ElementPropertyKeys.widthUm: widthUm,
    ElementPropertyKeys.heightUm: heightUm,
    ElementPropertyKeys.rotation: rotationDegrees,
    ElementPropertyKeys.visible: visible,
    ElementPropertyKeys.locked: locked,
    ElementPropertyKeys.printable: printable,
    ElementPropertyKeys.promptAtPrint: promptAtPrint,
    ElementPropertyKeys.rows: rows,
    ElementPropertyKeys.columns: columns,
    ElementPropertyKeys.cellData: cellData,
    ElementPropertyKeys.borderWidthUm: borderWidthUm,
    ElementPropertyKeys.fontFamily: fontFamily,
    ElementPropertyKeys.fontSizePt: fontSizePt,
  };

  @override
  TableElement applyPropertyOverrides(Map<String, Object?> overrides) {
    if (overrides.isEmpty) return this;
    final nextDeg = _rotationDeg(overrides, rotationDegrees);
    final rawCells = overrides[ElementPropertyKeys.cellData];
    final nextCells = rawCells is List
        ? rawCells
              .map(
                (r) => (r as List).map((c) => c.toString()).toList(growable: false),
              )
              .toList(growable: false)
        : cellData;
    return TableElement(
      id: id,
      name: _str(overrides, ElementPropertyKeys.name, name),
      xUm: _int(overrides, ElementPropertyKeys.xUm, xUm),
      yUm: _int(overrides, ElementPropertyKeys.yUm, yUm),
      widthUm: _int(overrides, ElementPropertyKeys.widthUm, widthUm),
      heightUm: _int(overrides, ElementPropertyKeys.heightUm, heightUm),
      rotation: LabelRotation.nearestOrthogonal(nextDeg),
      rotationDegrees: nextDeg,
      visible: _bool(overrides, ElementPropertyKeys.visible, visible),
      locked: _bool(overrides, ElementPropertyKeys.locked, locked),
      printable: _bool(overrides, ElementPropertyKeys.printable, printable),
      promptAtPrint: _bool(
        overrides,
        ElementPropertyKeys.promptAtPrint,
        promptAtPrint,
      ),
      rows: _int(overrides, ElementPropertyKeys.rows, rows),
      columns: _int(overrides, ElementPropertyKeys.columns, columns),
      cellData: nextCells,
      borderWidthUm: _int(
        overrides,
        ElementPropertyKeys.borderWidthUm,
        borderWidthUm,
      ),
      fontFamily: _str(overrides, ElementPropertyKeys.fontFamily, fontFamily),
      fontSizePt: _dbl(overrides, ElementPropertyKeys.fontSizePt, fontSizePt),
    );
  }

  factory TableElement.fromJson(Map<String, Object?> json) {
    final deg = LabelRotation.normalizeDegrees(
      (json['rotation'] as num?)?.toDouble() ?? 0.0,
    );
    final rawCells = json['cellData'] as List? ?? const [];
    final cells = rawCells
        .map((r) => (r as List).map((c) => c.toString()).toList(growable: false))
        .toList(growable: false);
    return TableElement(
      id: json['id'] as String,
      name: (json['name'] as String?) ?? 'Tablo',
      xUm: (json['xUm'] as num).toInt(),
      yUm: (json['yUm'] as num).toInt(),
      widthUm: (json['widthUm'] as num).toInt(),
      heightUm: (json['heightUm'] as num).toInt(),
      rotation: LabelRotation.nearestOrthogonal(deg),
      rotationDegrees: deg,
      visible: (json['visible'] as bool?) ?? true,
      locked: (json['locked'] as bool?) ?? false,
      printable: (json['printable'] as bool?) ?? true,
      promptAtPrint: (json['promptAtPrint'] as bool?) ?? false,
      rows: (json['rows'] as num?)?.toInt() ?? cells.length,
      columns: (json['columns'] as num?)?.toInt() ??
          (cells.isNotEmpty ? cells.first.length : 1),
      cellData: cells,
      borderWidthUm: (json['borderWidthUm'] as num?)?.toInt() ?? 300,
      fontFamily: (json['fontFamily'] as String?) ?? 'DejaVuSans',
      fontSizePt: (json['fontSizePt'] as num?)?.toDouble() ?? 8.0,
    );
  }
}

String _str(Map<String, Object?> map, String key, String fallback) {
  final value = map[key];
  return value is String ? value : fallback;
}

int _int(Map<String, Object?> map, String key, int fallback) {
  final value = map[key];
  return value is num ? value.toInt() : fallback;
}

double _dbl(Map<String, Object?> map, String key, double fallback) {
  final value = map[key];
  return value is num ? value.toDouble() : fallback;
}

bool _bool(Map<String, Object?> map, String key, bool fallback) {
  final value = map[key];
  return value is bool ? value : fallback;
}

LabelRotation _rotation(Map<String, Object?> map, LabelRotation fallback) {
  final value = map[ElementPropertyKeys.rotation];
  if (value is num) return LabelRotation.nearestOrthogonal(value.toDouble());
  return fallback;
}

double _rotationDeg(Map<String, Object?> map, double fallback) {
  final value = map[ElementPropertyKeys.rotation];
  if (value is num) return LabelRotation.normalizeDegrees(value.toDouble());
  return fallback;
}
