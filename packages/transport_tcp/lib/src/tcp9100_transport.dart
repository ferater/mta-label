/// Driverless Raw TCP Port 9100 printer transport (`dart:io` Socket).
library;

import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:mta_core_contracts/mta_core_contracts.dart';
import 'package:mta_label_domain/mta_label_domain.dart';

/// Pure-Dart Raw TCP/IP Port 9100 transport requiring zero OS printer drivers.
///
/// Works identically across Windows, macOS, Linux, Android, and the
/// self-hosted Dart Print Server.
class Tcp9100PrinterTransport implements PrinterTransport {
  const Tcp9100PrinterTransport();

  @override
  String get transportType => KnownTransports.tcp9100;

  @override
  Future<void> send({
    required PrinterProfile printer,
    required Uint8List payload,
    Duration timeout = const Duration(seconds: 10),
  }) async {
    if (printer.host.trim().isEmpty) {
      throw ArgumentError('Printer ${printer.name} has an empty host address');
    }

    Socket? socket;
    try {
      socket = await Socket.connect(
        printer.host.trim(),
        printer.port,
        timeout: timeout,
      );
      socket.add(payload);
      await socket.flush().timeout(timeout);
    } finally {
      await socket?.close();
    }
  }

  @override
  Future<Uint8List> queryRawStatus({
    required PrinterProfile printer,
    required Uint8List statusCommand,
    Duration timeout = const Duration(seconds: 3),
  }) async {
    if (printer.host.trim().isEmpty) {
      throw ArgumentError('Printer ${printer.name} has an empty host address');
    }

    Socket? socket;
    try {
      socket = await Socket.connect(
        printer.host.trim(),
        printer.port,
        timeout: timeout,
      );
      socket.add(statusCommand);
      await socket.flush().timeout(timeout);

      final builder = BytesBuilder(copy: false);
      final completer = Completer<Uint8List>();
      Timer? idleTimer;

      final sub = socket.listen(
        (chunk) {
          builder.add(chunk);
          idleTimer?.cancel();
          idleTimer = Timer(const Duration(milliseconds: 120), () {
            if (!completer.isCompleted) {
              completer.complete(builder.takeBytes());
            }
          });
        },
        onError: (Object err) {
          idleTimer?.cancel();
          if (!completer.isCompleted) completer.completeError(err);
        },
        onDone: () {
          idleTimer?.cancel();
          if (!completer.isCompleted) {
            completer.complete(builder.takeBytes());
          }
        },
      );

      try {
        return await completer.future.timeout(
          timeout,
          onTimeout: () => builder.takeBytes(),
        );
      } finally {
        idleTimer?.cancel();
        await sub.cancel();
      }
    } finally {
      await socket?.close();
    }
  }

  @override
  Future<TransportConnectionResult> testConnection({
    required PrinterProfile printer,
    Duration timeout = const Duration(seconds: 3),
  }) async {
    final watch = Stopwatch()..start();
    Socket? socket;
    try {
      socket = await Socket.connect(
        printer.host.trim(),
        printer.port,
        timeout: timeout,
      );
      watch.stop();
      return TransportConnectionResult(
        reachable: true,
        latencyMs: watch.elapsedMilliseconds,
      );
    } on Object catch (err) {
      watch.stop();
      return TransportConnectionResult(
        reachable: false,
        latencyMs: watch.elapsedMilliseconds,
        errorMessage: err.toString(),
      );
    } finally {
      await socket?.close();
    }
  }
}
