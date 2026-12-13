import 'dart:async';
import 'dart:convert';

import 'package:web_socket_channel/web_socket_channel.dart';

import '../../app/config.dart';

/// GraphQL subscription lewat WebSocket (protokol graphql-transport-ws).
Stream<Map<String, dynamic>> subscribeGraphql(
  String query,
  Map<String, dynamic> variables,
  String? token,
) {
  late StreamController<Map<String, dynamic>> controller;
  WebSocketChannel? channel;
  StreamSubscription? sub;

  void kirim(Map<String, dynamic> pesan) =>
      channel?.sink.add(jsonEncode(pesan));

  controller = StreamController<Map<String, dynamic>>(
    onListen: () {
      channel = WebSocketChannel.connect(
        Uri.parse(AppConfig.wsUrl),
        protocols: ['graphql-transport-ws'],
      );
      kirim({
        'type': 'connection_init',
        'payload': {if (token != null) 'Authorization': 'Bearer $token'},
      });
      sub = channel!.stream.listen(
        (raw) {
          final msg = jsonDecode(raw as String) as Map<String, dynamic>;
          switch (msg['type']) {
            case 'connection_ack':
              kirim({
                'id': '1',
                'type': 'subscribe',
                'payload': {'query': query, 'variables': variables},
              });
            case 'next':
              final payload = msg['payload'] as Map<String, dynamic>;
              final errors = payload['errors'] as List?;
              if (errors != null && errors.isNotEmpty) {
                controller.addError(
                  (errors.first as Map)['message'].toString(),
                );
              } else {
                controller.add(payload['data'] as Map<String, dynamic>);
              }
            case 'error':
              controller.addError('Koneksi real-time ditolak server.');
            case 'ping':
              kirim({'type': 'pong'});
            case 'complete':
              controller.close();
          }
        },
        onError: controller.addError,
        onDone: () {
          if (!controller.isClosed) controller.close();
        },
      );
    },
    onCancel: () async {
      kirim({'id': '1', 'type': 'complete'});
      await sub?.cancel();
      await channel?.sink.close();
    },
  );
  return controller.stream;
}
