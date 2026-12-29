/// Printer hardware profile, protocol identifiers, and live status models.
library;

/// Strategy for rendering text blocks (especially Turkish UTF-8 characters).
enum TextRenderMode {
  /// Use native printer font when supported; automatically rasterize text
  /// blocks containing unsupported glyphs (e.g. `ğ, ş, ı, İ`) or custom fonts
  /// to crisp 1-bit monochrome bitmaps at exact target DPI.
  smartHybrid,

  /// Always emit native printer text commands (`^A0`/`^A@`, `TEXT`, `#YT`/`#YN`).
  native,

  /// Render the entire label as a 1-bit monochrome bitmap (100% WYSIWYG).
  fullRaster;

  static TextRenderMode fromName(String value) {
    return TextRenderMode.values.firstWhere(
      (e) => e.name == value,
      orElse: () => TextRenderMode.smartHybrid,
    );
  }
}

/// Well-known built-in printer language protocol identifiers.
///
/// Protocols are represented as strings in [PrinterProfile] so new compiler
/// plugins can be registered without modifying core domain code (OCP).
abstract final class KnownProtocols {
  static const String zpl = 'zpl';
  static const String tspl = 'tspl';
  static const String easyplug = 'easyplug';
  static const String pdf = 'pdf';
}

/// Well-known transport identifiers (extensible via plugin registry).
abstract final class KnownTransports {
  static const String tcp9100 = 'tcp9100';
  static const String download = 'download';
}

/// Live printer operational state reported by bidirectional queries or TCP checks.
enum PrinterHealthState {
  ready,
  printing,
  headOpen,
  paperJam,
  outOfPaper,
  outOfRibbon,
  error,
  offline,
  unknown;

  static PrinterHealthState fromName(String value) {
    return PrinterHealthState.values.firstWhere(
      (e) => e.name == value,
      orElse: () => PrinterHealthState.unknown,
    );
  }
}

/// Immutable snapshot of a printer's live status.
class PrinterStatus {
  const PrinterStatus({
    required this.printerId,
    required this.state,
    required this.checkedAt,
    this.rawResponse,
    this.message,
  });

  final String printerId;
  final PrinterHealthState state;
  final DateTime checkedAt;
  final String? rawResponse;
  final String? message;

  Map<String, Object?> toJson() => {
    'printerId': printerId,
    'state': state.name,
    'checkedAt': checkedAt.toUtc().toIso8601String(),
    'rawResponse': rawResponse,
    'message': message,
  };

  factory PrinterStatus.fromJson(Map<String, Object?> json) {
    return PrinterStatus(
      printerId: json['printerId'] as String,
      state: PrinterHealthState.fromName(
        (json['state'] as String?) ?? 'unknown',
      ),
      checkedAt: DateTime.parse(json['checkedAt'] as String),
      rawResponse: json['rawResponse'] as String?,
      message: json['message'] as String?,
    );
  }
}

/// Immutable printer configuration profile stored on the central server.
class PrinterProfile {
  const PrinterProfile({
    required this.id,
    required this.name,
    required this.model,
    required this.protocolId,
    required this.host,
    required this.dpi,
    required this.maxWidthUm,
    this.transportType = KnownTransports.tcp9100,
    this.port = 9100,
    this.textRenderMode = TextRenderMode.smartHybrid,
    this.residentUnicodeFontName,
    this.isActive = true,
    required this.updatedAt,
  });

  final String id;
  final String name;
  final String model;
  final String protocolId;
  final String transportType;
  final String host;
  final int port;
  final int dpi;
  final int maxWidthUm;
  final TextRenderMode textRenderMode;

  /// Optional resident Unicode TTF font already installed on the printer
  /// (e.g. `E:TT0003M_.TTF` for ZPL, `ARIAL.TTF` for TSPL, `201` for EasyPlug `#YN`).
  final String? residentUnicodeFontName;

  final bool isActive;
  final DateTime updatedAt;

  /// Factory preset for Novexx / Avery Dennison ALX 924 (300 DPI, 104 mm).
  factory PrinterProfile.alx924Preset({
    required String id,
    required String name,
    required String host,
    int port = 9100,
    String protocolId = KnownProtocols.easyplug,
    DateTime? updatedAt,
  }) {
    return PrinterProfile(
      id: id,
      name: name,
      model: 'Novexx ALX 924',
      protocolId: protocolId,
      host: host,
      port: port,
      dpi: 300,
      maxWidthUm: 104000,
      textRenderMode: TextRenderMode.smartHybrid,
      updatedAt: updatedAt ?? DateTime.now().toUtc(),
    );
  }

  /// Factory preset for Gainscha GA-2408T (203 DPI, 104 mm).
  factory PrinterProfile.gainschaGa2408tPreset({
    required String id,
    required String name,
    required String host,
    int port = 9100,
    String protocolId = KnownProtocols.tspl,
    DateTime? updatedAt,
  }) {
    return PrinterProfile(
      id: id,
      name: name,
      model: 'Gainscha GA-2408T',
      protocolId: protocolId,
      host: host,
      port: port,
      dpi: 203,
      maxWidthUm: 104000,
      textRenderMode: TextRenderMode.smartHybrid,
      updatedAt: updatedAt ?? DateTime.now().toUtc(),
    );
  }

  PrinterProfile copyWith({
    String? id,
    String? name,
    String? model,
    String? protocolId,
    String? transportType,
    String? host,
    int? port,
    int? dpi,
    int? maxWidthUm,
    TextRenderMode? textRenderMode,
    String? residentUnicodeFontName,
    bool clearResidentUnicodeFont = false,
    bool? isActive,
    DateTime? updatedAt,
  }) {
    return PrinterProfile(
      id: id ?? this.id,
      name: name ?? this.name,
      model: model ?? this.model,
      protocolId: protocolId ?? this.protocolId,
      transportType: transportType ?? this.transportType,
      host: host ?? this.host,
      port: port ?? this.port,
      dpi: dpi ?? this.dpi,
      maxWidthUm: maxWidthUm ?? this.maxWidthUm,
      textRenderMode: textRenderMode ?? this.textRenderMode,
      residentUnicodeFontName: clearResidentUnicodeFont
          ? null
          : (residentUnicodeFontName ?? this.residentUnicodeFontName),
      isActive: isActive ?? this.isActive,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, Object?> toJson() => {
    'id': id,
    'name': name,
    'model': model,
    'protocolId': protocolId,
    'transportType': transportType,
    'host': host,
    'port': port,
    'dpi': dpi,
    'maxWidthUm': maxWidthUm,
    'textRenderMode': textRenderMode.name,
    'residentUnicodeFontName': residentUnicodeFontName,
    'isActive': isActive,
    'updatedAt': updatedAt.toUtc().toIso8601String(),
  };

  factory PrinterProfile.fromJson(Map<String, Object?> json) {
    return PrinterProfile(
      id: json['id'] as String,
      name: json['name'] as String,
      model: (json['model'] as String?) ?? '',
      protocolId: json['protocolId'] as String,
      transportType:
          (json['transportType'] as String?) ?? KnownTransports.tcp9100,
      host: (json['host'] as String?) ?? '',
      port: (json['port'] as num?)?.toInt() ?? 9100,
      dpi: (json['dpi'] as num?)?.toInt() ?? 203,
      maxWidthUm: (json['maxWidthUm'] as num?)?.toInt() ?? 104000,
      textRenderMode: TextRenderMode.fromName(
        (json['textRenderMode'] as String?) ?? 'smartHybrid',
      ),
      residentUnicodeFontName: json['residentUnicodeFontName'] as String?,
      isActive: (json['isActive'] as bool?) ?? true,
      updatedAt: json['updatedAt'] != null
          ? DateTime.parse(json['updatedAt'] as String)
          : DateTime.now().toUtc(),
    );
  }
}
