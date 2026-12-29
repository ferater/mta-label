/// SOLID PrinterTransport port for driverless raw byte delivery & status checks.
library;

import 'dart:typed_data';
import 'package:mta_label_domain/mta_label_domain.dart';

/// Connection probe outcome.
class TransportConnectionResult {
  const TransportConnectionResult({
    required this.reachable,
    required this.latencyMs,
    this.errorMessage,
  });

  final bool reachable;
  final int latencyMs;
  final String? errorMessage;
}

/// Strategy interface for physical/network printer transports (`tcp9100`, etc.).
abstract interface class PrinterTransport {
  String get transportType;

  /// Streams raw compiled command bytes directly to [printer] (driverless).
  Future<void> send({
    required PrinterProfile printer,
    required Uint8List payload,
    Duration timeout = const Duration(seconds: 10),
  });

  /// Sends [statusCommand] and reads optional bidirectional status bytes.
  Future<Uint8List> queryRawStatus({
    required PrinterProfile printer,
    required Uint8List statusCommand,
    Duration timeout = const Duration(seconds: 3),
  });

  /// Verifies basic reachability of [printer].
  Future<TransportConnectionResult> testConnection({
    required PrinterProfile printer,
    Duration timeout = const Duration(seconds: 3),
  });
}
