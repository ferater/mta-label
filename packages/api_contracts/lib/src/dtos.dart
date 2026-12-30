/// Shared typed REST & WebSocket DTOs between Flutter client and Dart server.
library;

import 'package:mta_label_domain/mta_label_domain.dart';

/// Request payload for `POST /api/v1/print-jobs` and `compile-preview`.
class CreatePrintJobRequest {
  const CreatePrintJobRequest({
    required this.baseTemplateId,
    this.variantId,
    this.baseTemplateSnapshot,
    this.variantSnapshot,
    this.runtimePrinterIdOverride,
    this.protocolOverride,
    this.printOrientationOverride,
    this.copies = 1,
    this.runtimeData = const {},
    this.counterScopes = const {},
    this.counterStartOverrides = const {},
    this.persistCounterOverrides = true,
  });

  final String baseTemplateId;
  final String? variantId;

  /// Optional unsaved in-memory Base template snapshot (e.g., for test prints
  /// from the 2D Designer before saving changes to the database).
  final BaseTemplate? baseTemplateSnapshot;

  /// Optional unsaved in-memory Product Variant snapshot paired with
  /// [baseTemplateSnapshot].
  final ProductVariant? variantSnapshot;
  final String? runtimePrinterIdOverride;
  final String? protocolOverride;

  /// Optional per-print orientation override (`0°`, `90°`, `180°`, `270°`);
  /// falls back to `BaseTemplate.media.printOrientation` when null.
  final LabelRotation? printOrientationOverride;
  final int copies;
  final Map<String, String> runtimeData;
  final Map<String, CounterScope> counterScopes;

  /// Optional explicit start values per counter key (e.g. `{'serial': 50}`),
  /// allowing recovery after a failed/jammed physical print.
  final Map<String, int> counterStartOverrides;

  /// When true (default), counter values used by a successful print update the
  /// persistent DB counter so the next print continues from where this job ended.
  /// When false, overridden counters are treated as one-off and DB stays untouched.
  final bool persistCounterOverrides;

  Map<String, Object?> toJson() => {
    'baseTemplateId': baseTemplateId,
    'variantId': variantId,
    if (baseTemplateSnapshot != null)
      'baseTemplateSnapshot': baseTemplateSnapshot!.toJson(),
    if (variantSnapshot != null) 'variantSnapshot': variantSnapshot!.toJson(),
    'runtimePrinterIdOverride': runtimePrinterIdOverride,
    'protocolOverride': protocolOverride,
    if (printOrientationOverride != null)
      'printOrientationOverride': printOrientationOverride!.degrees,
    'copies': copies,
    'runtimeData': runtimeData,
    'counterScopes': counterScopes.map((k, v) => MapEntry(k, v.name)),
    'counterStartOverrides': counterStartOverrides,
    'persistCounterOverrides': persistCounterOverrides,
  };

  factory CreatePrintJobRequest.fromJson(Map<String, Object?> json) {
    final rawData = (json['runtimeData'] as Map?) ?? const {};
    final rawScopes = (json['counterScopes'] as Map?) ?? const {};
    final rawStarts = (json['counterStartOverrides'] as Map?) ?? const {};
    final rawBaseSnap = json['baseTemplateSnapshot'];
    final rawVarSnap = json['variantSnapshot'];
    final starts = <String, int>{};
    for (final entry in rawStarts.entries) {
      final v = entry.value;
      final parsed = v is num ? v.toInt() : int.tryParse(v.toString());
      if (parsed != null) {
        starts[entry.key.toString()] = parsed;
      }
    }
    return CreatePrintJobRequest(
      baseTemplateId: json['baseTemplateId'] as String,
      variantId: json['variantId'] as String?,
      baseTemplateSnapshot: rawBaseSnap is Map
          ? BaseTemplate.fromJson(rawBaseSnap.cast<String, Object?>())
          : null,
      variantSnapshot: rawVarSnap is Map
          ? ProductVariant.fromJson(rawVarSnap.cast<String, Object?>())
          : null,
      runtimePrinterIdOverride: json['runtimePrinterIdOverride'] as String?,
      protocolOverride: json['protocolOverride'] as String?,
      printOrientationOverride: json['printOrientationOverride'] is num
          ? LabelRotation.fromDegrees(
              (json['printOrientationOverride'] as num).toInt(),
            )
          : null,
      copies: (json['copies'] as num?)?.toInt() ?? 1,
      runtimeData: rawData.map((k, v) => MapEntry(k.toString(), v.toString())),
      counterScopes: rawScopes.map(
        (k, v) => MapEntry(k.toString(), CounterScope.fromName(v.toString())),
      ),
      counterStartOverrides: starts,
      persistCounterOverrides:
          (json['persistCounterOverrides'] as bool?) ?? true,
    );
  }
}

/// How serial counters should behave when reprinting a historical print job.
enum ReprintCounterMode {
  /// Reprints the exact same serial number(s) recorded on the original job
  /// without advancing the persistent database counter.
  sameNumber,

  /// Allocates and persists the next sequential serial number(s) from the
  /// active counter state.
  nextNumber;

  static ReprintCounterMode fromName(String? value) {
    return ReprintCounterMode.values.firstWhere(
      (e) => e.name == value,
      orElse: () => ReprintCounterMode.sameNumber,
    );
  }
}

/// Request payload for `POST /api/v1/print-jobs/:id/reprint`.
class ReprintJobRequest {
  const ReprintJobRequest({
    this.runtimePrinterIdOverride,
    this.copies,
    this.counterMode = ReprintCounterMode.sameNumber,
  });

  final String? runtimePrinterIdOverride;
  final int? copies;
  final ReprintCounterMode counterMode;

  Map<String, Object?> toJson() => {
    if (runtimePrinterIdOverride != null)
      'runtimePrinterIdOverride': runtimePrinterIdOverride,
    if (copies != null) 'copies': copies,
    'counterMode': counterMode.name,
  };

  factory ReprintJobRequest.fromJson(Map<String, Object?> json) {
    return ReprintJobRequest(
      runtimePrinterIdOverride: json['runtimePrinterIdOverride'] as String?,
      copies: (json['copies'] as num?)?.toInt(),
      counterMode: ReprintCounterMode.fromName(json['counterMode'] as String?),
    );
  }
}

/// Request payload for `POST /api/v1/variants/:id/promote-to-base`.
class PromoteToBaseRequest {
  const PromoteToBaseRequest({
    required this.promoteAll,
    this.elementId,
    this.propertyKey,
  });

  /// When true, promotes ALL overrides on the variant to Base.
  /// When false, promotes only [elementId] (and optionally [propertyKey]).
  final bool promoteAll;
  final String? elementId;
  final String? propertyKey;

  Map<String, Object?> toJson() => {
    'promoteAll': promoteAll,
    'elementId': elementId,
    'propertyKey': propertyKey,
  };

  factory PromoteToBaseRequest.fromJson(Map<String, Object?> json) {
    return PromoteToBaseRequest(
      promoteAll: (json['promoteAll'] as bool?) ?? false,
      elementId: json['elementId'] as String?,
      propertyKey: json['propertyKey'] as String?,
    );
  }
}

/// Typed live WebSocket event envelope broadcast from `WS /ws/events`.
class ServerEventMessage {
  const ServerEventMessage({
    required this.type,
    required this.payload,
    required this.timestamp,
  });

  static const String printerStatusChanged = 'printer.statusChanged';
  static const String printJobUpdated = 'printJob.updated';
  static const String templateUpdated = 'template.updated';

  final String type;
  final Map<String, Object?> payload;
  final DateTime timestamp;

  Map<String, Object?> toJson() => {
    'type': type,
    'payload': payload,
    'timestamp': timestamp.toUtc().toIso8601String(),
  };

  factory ServerEventMessage.fromJson(Map<String, Object?> json) {
    return ServerEventMessage(
      type: json['type'] as String,
      payload: ((json['payload'] as Map?) ?? const {}).cast<String, Object?>(),
      timestamp: DateTime.parse(json['timestamp'] as String),
    );
  }
}
