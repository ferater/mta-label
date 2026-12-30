/// Immutable print history record and job lifecycle status.
library;

/// Lifecycle state of a print job in the central server FIFO queue.
enum PrintJobStatus {
  queued,
  printing,
  completed,
  failed,
  cancelled;

  static PrintJobStatus fromName(String value) {
    return PrintJobStatus.values.firstWhere(
      (e) => e.name == value,
      orElse: () => PrintJobStatus.queued,
    );
  }
}

/// Immutable audit log entry for every print execution.
class PrintJobRecord {
  const PrintJobRecord({
    required this.id,
    required this.baseTemplateId,
    required this.printerId,
    required this.printerNameSnapshot,
    required this.protocolUsed,
    required this.copies,
    required this.status,
    required this.createdAt,
    this.variantId,
    this.errorMessage,
    this.resolvedDataSnapshot = const {},
    this.counterRangeUsed,
    this.completedAt,
  });

  final String id;
  final String baseTemplateId;
  final String? variantId;
  final String printerId;
  final String printerNameSnapshot;
  final String protocolUsed;
  final int copies;
  final PrintJobStatus status;
  final String? errorMessage;
  final Map<String, String> resolvedDataSnapshot;
  final String? counterRangeUsed;
  final DateTime createdAt;
  final DateTime? completedAt;

  PrintJobRecord copyWith({
    PrintJobStatus? status,
    String? errorMessage,
    Map<String, String>? resolvedDataSnapshot,
    String? counterRangeUsed,
    DateTime? completedAt,
  }) {
    return PrintJobRecord(
      id: id,
      baseTemplateId: baseTemplateId,
      variantId: variantId,
      printerId: printerId,
      printerNameSnapshot: printerNameSnapshot,
      protocolUsed: protocolUsed,
      copies: copies,
      status: status ?? this.status,
      errorMessage: errorMessage ?? this.errorMessage,
      resolvedDataSnapshot: resolvedDataSnapshot != null
          ? Map<String, String>.unmodifiable(resolvedDataSnapshot)
          : this.resolvedDataSnapshot,
      counterRangeUsed: counterRangeUsed ?? this.counterRangeUsed,
      createdAt: createdAt,
      completedAt: completedAt ?? this.completedAt,
    );
  }

  Map<String, Object?> toJson() => {
    'id': id,
    'baseTemplateId': baseTemplateId,
    'variantId': variantId,
    'printerId': printerId,
    'printerNameSnapshot': printerNameSnapshot,
    'protocolUsed': protocolUsed,
    'copies': copies,
    'status': status.name,
    'errorMessage': errorMessage,
    'resolvedDataSnapshot': resolvedDataSnapshot,
    'counterRangeUsed': counterRangeUsed,
    'createdAt': createdAt.toUtc().toIso8601String(),
    'completedAt': completedAt?.toUtc().toIso8601String(),
  };

  factory PrintJobRecord.fromJson(Map<String, Object?> json) {
    final rawSnapshot = json['resolvedDataSnapshot'];
    final snapshot = rawSnapshot is Map
        ? rawSnapshot.map((k, v) => MapEntry(k.toString(), v.toString()))
        : const <String, String>{};
    return PrintJobRecord(
      id: json['id'] as String,
      baseTemplateId: json['baseTemplateId'] as String,
      variantId: json['variantId'] as String?,
      printerId: json['printerId'] as String,
      printerNameSnapshot: (json['printerNameSnapshot'] as String?) ?? '',
      protocolUsed: (json['protocolUsed'] as String?) ?? '',
      copies: (json['copies'] as num?)?.toInt() ?? 1,
      status: PrintJobStatus.fromName((json['status'] as String?) ?? 'queued'),
      errorMessage: json['errorMessage'] as String?,
      resolvedDataSnapshot: Map<String, String>.unmodifiable(snapshot),
      counterRangeUsed: json['counterRangeUsed'] as String?,
      createdAt: DateTime.parse(json['createdAt'] as String),
      completedAt: json['completedAt'] != null
          ? DateTime.parse(json['completedAt'] as String)
          : null,
    );
  }
}
