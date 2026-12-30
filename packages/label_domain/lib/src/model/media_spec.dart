/// Physical label media and multi-up sheet geometry specification.
library;

import '../units/micrometer.dart';

/// Thermal media detection sensor mode.
enum MediaSensorType {
  gap,
  blackMark,
  continuous;

  static MediaSensorType fromName(String value) {
    return MediaSensorType.values.firstWhere(
      (e) => e.name == value,
      orElse: () => MediaSensorType.gap,
    );
  }
}

/// Immutable physical label and sheet layout definition (all units in `µm`).
class MediaSpec {
  const MediaSpec({
    required this.widthUm,
    required this.heightUm,
    this.sensorType = MediaSensorType.gap,
    this.printOrientation = LabelRotation.deg0,
    this.gapUm = 3000,
    this.gapOffsetUm = 0,
    this.columns = 1,
    this.rows = 1,
    this.horizontalGapUm = 2000,
    this.verticalGapUm = 3000,
    this.sheetPageWidthUm,
    this.sheetPageHeightUm,
    this.sheetMarginLeftUm = 0,
    this.sheetMarginTopUm = 0,
  }) : assert(widthUm > 0, 'widthUm must be positive'),
       assert(heightUm > 0, 'heightUm must be positive'),
       assert(columns >= 1, 'columns must be >= 1'),
       assert(rows >= 1, 'rows must be >= 1');

  /// Single label width in micrometers.
  final int widthUm;

  /// Single label height in micrometers.
  final int heightUm;

  /// Roll media sensor mode (`gap`, `blackMark`, `continuous`).
  final MediaSensorType sensorType;

  /// Whole-label print orientation relative to the physical thermal roll feed
  /// axis (`0°`, `90°`, `180°`, `270°` clockwise).
  final LabelRotation printOrientation;

  /// Whether [printOrientation] swaps design width and height on the physical roll.
  bool get swapsPhysicalAxes =>
      printOrientation == LabelRotation.deg90 ||
      printOrientation == LabelRotation.deg270;

  /// Physical roll width across the printhead in micrometers.
  int get physicalWidthUm => swapsPhysicalAxes ? heightUm : widthUm;

  /// Physical roll length along the feed direction in micrometers.
  int get physicalHeightUm => swapsPhysicalAxes ? widthUm : heightUm;

  /// Gap or black-mark height in micrometers.
  final int gapUm;

  /// Optional sensor offset in micrometers.
  final int gapOffsetUm;

  /// Labels across (for multi-up rolls or A4 sheets).
  final int columns;

  /// Labels down per page (for A4/sheet PDF layouts).
  final int rows;

  /// Horizontal spacing between columns in micrometers.
  final int horizontalGapUm;

  /// Vertical spacing between rows in micrometers.
  final int verticalGapUm;

  /// Optional sheet page width in micrometers (e.g., A4 = `210000`).
  final int? sheetPageWidthUm;

  /// Optional sheet page height in micrometers (e.g., A4 = `297000`).
  final int? sheetPageHeightUm;

  /// Sheet left margin in micrometers.
  final int sheetMarginLeftUm;

  /// Sheet top margin in micrometers.
  final int sheetMarginTopUm;

  /// Whether this media targets a multi-up sheet (e.g. A4 laser/PDF).
  bool get isMultiUpSheet =>
      sheetPageWidthUm != null && sheetPageHeightUm != null;

  MediaSpec copyWith({
    int? widthUm,
    int? heightUm,
    MediaSensorType? sensorType,
    LabelRotation? printOrientation,
    int? gapUm,
    int? gapOffsetUm,
    int? columns,
    int? rows,
    int? horizontalGapUm,
    int? verticalGapUm,
    int? sheetPageWidthUm,
    int? sheetPageHeightUm,
    int? sheetMarginLeftUm,
    int? sheetMarginTopUm,
  }) {
    return MediaSpec(
      widthUm: widthUm ?? this.widthUm,
      heightUm: heightUm ?? this.heightUm,
      sensorType: sensorType ?? this.sensorType,
      printOrientation: printOrientation ?? this.printOrientation,
      gapUm: gapUm ?? this.gapUm,
      gapOffsetUm: gapOffsetUm ?? this.gapOffsetUm,
      columns: columns ?? this.columns,
      rows: rows ?? this.rows,
      horizontalGapUm: horizontalGapUm ?? this.horizontalGapUm,
      verticalGapUm: verticalGapUm ?? this.verticalGapUm,
      sheetPageWidthUm: sheetPageWidthUm ?? this.sheetPageWidthUm,
      sheetPageHeightUm: sheetPageHeightUm ?? this.sheetPageHeightUm,
      sheetMarginLeftUm: sheetMarginLeftUm ?? this.sheetMarginLeftUm,
      sheetMarginTopUm: sheetMarginTopUm ?? this.sheetMarginTopUm,
    );
  }

  Map<String, Object?> toJson() => {
    'widthUm': widthUm,
    'heightUm': heightUm,
    'sensorType': sensorType.name,
    'printOrientation': printOrientation.degrees,
    'gapUm': gapUm,
    'gapOffsetUm': gapOffsetUm,
    'columns': columns,
    'rows': rows,
    'horizontalGapUm': horizontalGapUm,
    'verticalGapUm': verticalGapUm,
    'sheetPageWidthUm': sheetPageWidthUm,
    'sheetPageHeightUm': sheetPageHeightUm,
    'sheetMarginLeftUm': sheetMarginLeftUm,
    'sheetMarginTopUm': sheetMarginTopUm,
  };

  factory MediaSpec.fromJson(Map<String, Object?> json) {
    return MediaSpec(
      widthUm: (json['widthUm'] as num).toInt(),
      heightUm: (json['heightUm'] as num).toInt(),
      sensorType: MediaSensorType.fromName(
        (json['sensorType'] as String?) ?? 'gap',
      ),
      printOrientation: LabelRotation.fromDegrees(
        (json['printOrientation'] as num?)?.toInt() ?? 0,
      ),
      gapUm: (json['gapUm'] as num?)?.toInt() ?? 3000,
      gapOffsetUm: (json['gapOffsetUm'] as num?)?.toInt() ?? 0,
      columns: (json['columns'] as num?)?.toInt() ?? 1,
      rows: (json['rows'] as num?)?.toInt() ?? 1,
      horizontalGapUm: (json['horizontalGapUm'] as num?)?.toInt() ?? 2000,
      verticalGapUm: (json['verticalGapUm'] as num?)?.toInt() ?? 3000,
      sheetPageWidthUm: (json['sheetPageWidthUm'] as num?)?.toInt(),
      sheetPageHeightUm: (json['sheetPageHeightUm'] as num?)?.toInt(),
      sheetMarginLeftUm: (json['sheetMarginLeftUm'] as num?)?.toInt() ?? 0,
      sheetMarginTopUm: (json['sheetMarginTopUm'] as num?)?.toInt() ?? 0,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is MediaSpec &&
          widthUm == other.widthUm &&
          heightUm == other.heightUm &&
          sensorType == other.sensorType &&
          printOrientation == other.printOrientation &&
          gapUm == other.gapUm &&
          gapOffsetUm == other.gapOffsetUm &&
          columns == other.columns &&
          rows == other.rows &&
          horizontalGapUm == other.horizontalGapUm &&
          verticalGapUm == other.verticalGapUm &&
          sheetPageWidthUm == other.sheetPageWidthUm &&
          sheetPageHeightUm == other.sheetPageHeightUm &&
          sheetMarginLeftUm == other.sheetMarginLeftUm &&
          sheetMarginTopUm == other.sheetMarginTopUm;

  @override
  int get hashCode => Object.hash(
    widthUm,
    heightUm,
    sensorType,
    printOrientation,
    gapUm,
    gapOffsetUm,
    columns,
    rows,
    horizontalGapUm,
    verticalGapUm,
    sheetPageWidthUm,
    sheetPageHeightUm,
    sheetMarginLeftUm,
    sheetMarginTopUm,
  );
}
