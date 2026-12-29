/// Pure-Dart device-independent physical unit conversions.
///
/// All coordinates and dimensions in MTA-Label are stored as integer
/// micrometers (`1 mm = 1000 µm`, `1 inch = 25400 µm`) to prevent
/// floating-point drift across undo/redo, override diffing, and multi-DPI
/// compilation (203 / 300 / 600 DPI).
library;

/// Exact integer micrometers per millimeter.
const int umPerMm = 1000;

/// Exact integer micrometers per inch (`25.4 mm`).
const int umPerInch = 25400;

/// Exact typographic points per inch (`72 pt = 1 inch`).
const double ptPerInch = 72.0;

/// Supported orthogonal element rotations in degrees.
enum LabelRotation {
  deg0(0),
  deg90(90),
  deg180(180),
  deg270(270);

  const LabelRotation(this.degrees);

  /// Rotation angle in clockwise degrees.
  final int degrees;

  /// Normalizes any angle in degrees into `[0.0, 360.0)`.
  static double normalizeDegrees(double value) {
    final mod = value % 360.0;
    return mod < 0 ? mod + 360.0 : mod;
  }

  /// Whether [degrees] is effectively orthogonal (`0°`, `90°`, `180°`, or `270°`).
  static bool isOrthogonalDegrees(double degrees, {double tolerance = 0.5}) {
    final norm = normalizeDegrees(degrees);
    for (final ortho in const [0.0, 90.0, 180.0, 270.0, 360.0]) {
      if ((norm - ortho).abs() <= tolerance) return true;
    }
    return false;
  }

  /// Snaps any arbitrary angle to the nearest orthogonal [LabelRotation].
  static LabelRotation nearestOrthogonal(double degrees) {
    final norm = normalizeDegrees(degrees);
    final quadrant = ((norm + 45.0) ~/ 90) % 4;
    return switch (quadrant) {
      1 => LabelRotation.deg90,
      2 => LabelRotation.deg180,
      3 => LabelRotation.deg270,
      _ => LabelRotation.deg0,
    };
  }

  /// Parses an integer degree value, defaulting to [deg0] if unknown.
  static LabelRotation fromDegrees(int value) {
    final normalized = ((value % 360) + 360) % 360;
    return switch (normalized) {
      90 => LabelRotation.deg90,
      180 => LabelRotation.deg180,
      270 => LabelRotation.deg270,
      _ => LabelRotation.deg0,
    };
  }
}

/// Pure, stateless converter between micrometers, millimeters, points, and dots.
abstract final class DotConverter {
  /// Converts physical micrometers to integer printer dots at [dpi].
  static int umToDots(int um, int dpi) {
    if (dpi <= 0) {
      throw ArgumentError.value(dpi, 'dpi', 'DPI must be positive');
    }
    return (um * dpi / umPerInch).round();
  }

  /// Converts printer dots at [dpi] back to integer micrometers.
  static int dotsToUm(int dots, int dpi) {
    if (dpi <= 0) {
      throw ArgumentError.value(dpi, 'dpi', 'DPI must be positive');
    }
    return (dots * umPerInch / dpi).round();
  }

  /// Converts micrometers to millimeters.
  static double umToMm(int um) => um / umPerMm;

  /// Converts millimeters to integer micrometers.
  static int mmToUm(double mm) => (mm * umPerMm).round();

  /// Converts typographic points (`1/72 in`) to integer micrometers.
  static int ptToUm(double pt) => (pt * umPerInch / ptPerInch).round();

  /// Converts typographic points directly to integer dots at [dpi].
  static int ptToDots(double pt, int dpi) {
    if (dpi <= 0) {
      throw ArgumentError.value(dpi, 'dpi', 'DPI must be positive');
    }
    return (pt * dpi / ptPerInch).round();
  }

  /// Converts micrometers to typographic points (`1/72 in`).
  static double umToPt(int um) => um * ptPerInch / umPerInch;
}
