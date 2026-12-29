import 'dart:typed_data';

import 'package:mta_label_domain/mta_label_domain.dart';

bool get supportsDirectTcp9100 => false;

Future<void> sendDirectTcp9100({
  required PrinterProfile printer,
  required Uint8List payload,
}) {
  throw UnsupportedError(
    'Direct TCP 9100 sockets are blocked in web browsers; use the LAN Print Server.',
  );
}
