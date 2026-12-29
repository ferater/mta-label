/// Platform-safe direct TCP 9100 bridge (active on Desktop/Android, disabled on Web).
library;

import 'dart:typed_data';

import 'package:mta_label_domain/mta_label_domain.dart';

import 'direct_tcp_stub.dart'
    if (dart.library.io) 'direct_tcp_io.dart'
    as impl;

bool get supportsDirectTcp9100 => impl.supportsDirectTcp9100;

Future<void> sendDirectTcp9100({
  required PrinterProfile printer,
  required Uint8List payload,
}) => impl.sendDirectTcp9100(printer: printer, payload: payload);
