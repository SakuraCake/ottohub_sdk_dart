import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:ottohub_sdk_dart/ottohub_sdk_dart.dart';
import 'package:test/test.dart';

OttohubClient createClient(
  Future<http.Response> Function(http.Request) send, {
  OttohubErrorLogger? logger,
}) {
  final client = OttohubClient(
    token: 'test-only',
    options: OttohubOptions(
      requestTimeout: const Duration(seconds: 2),
      retryPolicy: const RetryPolicy.none(),
      httpClient: MockClient(send),
      jsonParsingMode: JsonParsingMode.strict,
      errorLogger: logger,
    ),
  );
  addTearDown(client.close);
  return client;
}

void main() {
  for (final (mode, name, color, hex) in [
    (1, 'scroll', 0xffffff, 'ffffff'),
    (4, 'bottom', 0x00ab01, '00ab01'),
    (5, 'top', 0xffffd54f, 'ffd54f'),
  ]) {
    test('posts $name danmaku using the server wire format', () async {
      final client = createClient((request) async {
        expect(request.method, 'POST');
        expect(request.url.path, '/api/danmaku');
        expect(jsonDecode(utf8.decode(request.bodyBytes)), {
          'token': 'test-only',
          'vid': 42,
          'text': '仅测试',
          'time': 1.25,
          'mode': name,
          'color': hex,
          'font_size': '25px',
          'render': '',
        });
        return http.Response('{"status":"success","data":{}}', 200);
      });
      await client.comments.sendDanmaku(
        videoId: '42',
        text: '仅测试',
        time: 1.25,
        mode: mode,
        color: color,
        fontSize: 25.0,
        render: 0,
      );
    });
  }

  test('decodes both bare and wrapped danmaku arrays', () async {
    final list = [
      {'danmaku_id': 11, 'time': 1.25, 'text': 'test', 'color': '#00ab01'},
    ];
    for (final data in [
      list,
      {'data': list},
    ]) {
      final client = createClient(
        (request) async =>
            http.Response(jsonEncode({'status': 'success', 'data': data}), 200),
      );
      final item = (await client.comments.danmaku('42')).data.items.single;
      expect(item.id, '11');
      expect(item.time, 1.25);
      expect(item.text, 'test');
      expect(item.string('color'), '#00ab01');
    }
  });

  test('reports known error identifiers without exposing free text', () async {
    for (final message in ['error_color', 'system_error', 'private text']) {
      final events = <OttohubErrorEvent>[];
      final client = createClient(
        (_) async => http.Response(
          jsonEncode({'status': 'error', 'message': message}),
          400,
        ),
        logger: events.add,
      );
      await expectLater(
        client.comments.sendDanmaku(
          videoId: '42',
          text: 'test',
          time: 0,
          mode: 1,
          color: 0xffffff,
          fontSize: 25,
          render: 0,
        ),
        throwsA(isA<OttohubApiException>()),
      );
      expect(events.single.apiCode, message == 'private text' ? null : message);
      expect(events.single.message, isNot(contains('private text')));
    }
  });
}
