import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:mta_label_domain/mta_label_domain.dart';
import 'package:mta_transport_tcp/mta_transport_tcp.dart';
import 'package:test/test.dart';

void main() {
  test('streams raw bytes & reads bidirectional status over local mock TCP 9100', () async {
    final received = BytesBuilder();
    final server = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(server.close);

    final sub = server.listen((client) {
      client.listen((data) {
        received.add(data);
        if (data.length == 3 &&
            data[0] == 0x1B &&
            data[1] == 0x21 &&
            data[2] == 0x3F) {
          client.add(const [0x00]); // TSPL ready!
        }
      });
    });
    addTearDown(sub.cancel);

    const transport = Tcp9100PrinterTransport();
    final printer = PrinterProfile.gainschaGa2408tPreset(
      id: 'mock-ga',
      name: 'Mock GA-2408T',
      host: InternetAddress.loopbackIPv4.address,
      port: server.port,
      updatedAt: DateTime.utc(2026, 12, 28),
    );

    final probe = await transport.testConnection(printer: printer);
    expect(probe.reachable, isTrue);

    final payload = Uint8List.fromList(utf8.encode('SIZE 100 mm, 50 mm\r\n'));
    await transport.send(printer: printer, payload: payload);

    final status = await transport.queryRawStatus(
      printer: printer,
      statusCommand: Uint8List.fromList(const [0x1B, 0x21, 0x3F]),
    );
    expect(status, equals([0x00]));
    expect(
      utf8.decode(received.takeBytes(), allowMalformed: true),
      contains('SIZE 100 mm, 50 mm'),
    );
  });
}
