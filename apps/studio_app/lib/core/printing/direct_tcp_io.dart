import 'dart:typed_data';

import 'package:mta_label_domain/mta_label_domain.dart';
import 'package:mta_transport_tcp/mta_transport_tcp.dart';

bool get supportsDirectTcp9100 => true;

Future<void> sendDirectTcp9100({
  required PrinterProfile printer,
  required Uint8List payload,
}) {
  const transport = Tcp9100PrinterTransport();
  return transport.send(printer: printer, payload: payload);
}
