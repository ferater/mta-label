/// Live WebSocket event broadcaster for printer statuses and print jobs.
library;

import 'dart:convert';

import 'package:mta_api_contracts/mta_api_contracts.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

/// Manages connected WebSocket clients and broadcasts typed [ServerEventMessage]s.
class ServerEventHub {
  final Set<WebSocketChannel> _clients = <WebSocketChannel>{};

  int get connectedCount => _clients.length;

  void attach(WebSocketChannel channel) {
    _clients.add(channel);
    channel.stream.listen(
      (_) {},
      onDone: () => _clients.remove(channel),
      onError: (_) => _clients.remove(channel),
      cancelOnError: true,
    );
  }

  void broadcast(String type, Map<String, Object?> payload) {
    if (_clients.isEmpty) return;
    final msg = ServerEventMessage(
      type: type,
      payload: payload,
      timestamp: DateTime.now().toUtc(),
    );
    final encoded = jsonEncode(msg.toJson());
    final dead = <WebSocketChannel>[];
    for (final client in _clients) {
      try {
        client.sink.add(encoded);
      } on Object {
        dead.add(client);
      }
    }
    _clients.removeAll(dead);
  }

  Future<void> closeAll() async {
    final snapshot = List<WebSocketChannel>.from(_clients);
    _clients.clear();
    for (final client in snapshot) {
      await client.sink.close();
    }
  }
}
