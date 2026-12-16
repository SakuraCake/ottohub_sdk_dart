import 'dart:async';
import 'dart:io';

import 'package:ottohub_sdk_dart/ottohub_sdk_dart.dart';
import 'package:test/test.dart';

void main() {
  test('connects, sends, receives, and closes a chat WebSocket', () async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    final receivedPing = Completer<void>();
    final socketSubscription = server.transform(WebSocketTransformer()).listen((
      socket,
    ) {
      socket.listen((message) {
        if (message == '{"type":"ping"}') {
          receivedPing.complete();
          socket.add('{"type":"pong"}');
        }
      });
    });
    final client = OttohubClient(
      options: OttohubOptions(
        requestTimeout: const Duration(seconds: 2),
        retryPolicy: const RetryPolicy.none(),
        chatBaseUri: Uri(
          scheme: 'http',
          host: InternetAddress.loopbackIPv4.address,
          port: server.port,
        ),
      ),
    )..chatToken = 'test-token';

    try {
      final connection = client.chat.connect('room 1');
      connection.send({'type': 'ping'});

      expect(
        await connection.stream.first.timeout(const Duration(seconds: 2)),
        '{"type":"pong"}',
      );
      await receivedPing.future.timeout(const Duration(seconds: 2));
      await connection.close();
    } finally {
      client.close();
      await socketSubscription.cancel();
      await server.close(force: true);
    }
  });
}
