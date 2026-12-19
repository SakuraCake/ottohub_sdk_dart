import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:ottohub_sdk_dart/ottohub_sdk_dart.dart';
import 'package:test/test.dart';

void main() {
  test('sends to the selected UID with credentials only in the body', () async {
    var sent = 0;
    final client = OttohubClient(
      token: 'demo',
      options: OttohubOptions(
        requestTimeout: const Duration(seconds: 2),
        retryPolicy: const RetryPolicy.none(),
        httpClient: MockClient((request) async {
          sent++;
          expect(request.method, 'POST');
          expect(request.url.path, '/api/im/messages');
          expect(request.url.hasQuery, isFalse);
          expect(jsonDecode(utf8.decode(request.bodyBytes)), {
            'token': 'demo',
            'receiver': 42,
            'message': r'甲\n乙',
          });
          return http.Response('{"status":"success","data":{}}', 200);
        }),
      ),
    );
    addTearDown(client.close);
    expect(
      () => client.messages.sendMessage(receiver: 0, message: 'system'),
      throwsArgumentError,
    );
    expect(
      () => client.messages.sendMessage(receiver: 1, message: ' '),
      throwsArgumentError,
    );
    await client.messages.sendMessage(receiver: 42, message: '甲\r\n乙');
    expect(sent, 1);
  });

  test(
    'recalls only server IDs, keeping the token in the DELETE body',
    () async {
      final requests = <http.Request>[];
      final client = OttohubClient(
        token: 'demo',
        options: OttohubOptions(
          requestTimeout: const Duration(seconds: 2),
          retryPolicy: const RetryPolicy.none(),
          httpClient: MockClient((request) async {
            requests.add(request);
            return http.Response('{"status":"success","data":{}}', 200);
          }),
        ),
      );
      addTearDown(client.close);
      for (final id in [-2, 0]) {
        expect(() => client.messages.recallMessage(id), throwsArgumentError);
      }
      await client.messages.recallMessage(918);
      final request = requests.single;
      expect(request.method, 'DELETE');
      expect(request.url.path, '/api/im/messages/918');
      expect(request.url.hasQuery, isFalse);
      expect(jsonDecode(utf8.decode(request.bodyBytes)), {'token': 'demo'});
    },
  );

  group('Read-only inbox', () {
    late OttohubClient client;
    late List<Uri> calls;
    late Map<String, Object> data;
    setUp(() {
      calls = [];
      data = {};
      client = OttohubClient(
        options: OttohubOptions(
          requestTimeout: const Duration(seconds: 2),
          retryPolicy: const RetryPolicy.none(),
          jsonParsingMode: JsonParsingMode.strict,
          httpClient: MockClient((request) async {
            expect(request.method, 'GET');
            expect(request.url.queryParameters['token'], 'test');
            calls.add(request.url);
            return http.Response(
              jsonEncode({'status': 'success', 'data': data}),
              200,
            );
          }),
        ),
        token: 'test',
      );
    });
    tearDown(() => client.close());

    test(
      'uses the supported inbox page size, preserving custom offsets',
      () async {
        data['user_list'] = [
          {'uid': 42, 'username': 'demo', 'new_message_num': 1},
        ];
        final page = await client.messages.conversations(offset: 12);
        expect(calls.single.path, '/api/im/conversations');
        expect(calls.single.queryParameters, containsPair('offset', '12'));
        expect(calls.single.queryParameters, containsPair('num', '12'));
        expect(page.data.items.single.id, '42');
        data = {'friend_list': <Object>[]};
        expect(
          (await client.messages.conversations(limit: 5)).data.items,
          isEmpty,
        );
        expect(calls.last.queryParameters['num'], '5');
      },
    );

    test(
      'accepts string UIDs and still rejects malformed identities',
      () async {
        data['user_list'] = [
          {'uid': '42'},
        ];
        expect(
          (await client.messages.conversations()).data.items.single.id,
          '42',
        );
        data['user_list'] = [
          {'uid': false},
        ];
        await expectLater(
          client.messages.conversations(),
          throwsA(isA<OttohubFormatException>()),
        );
      },
    );

    test('decodes private and system threads with message_list', () async {
      data['message_list'] = [
        {'msg_id': 18, 'sender': 0, 'content': 'example'},
      ];
      final notices = await client.messages.systemMessages(
        offset: 20,
        limit: 8,
      );
      expect(calls.single.path, '/api/im/conversations/0/messages');
      expect(calls.single.queryParameters, containsPair('offset', '20'));
      expect(calls.single.queryParameters, containsPair('num', '8'));
      expect(calls.single.queryParameters, containsPair('if_time_desc', '1'));
      expect(notices.data.items.single.integer('msg_id'), 18);
      final thread = await client.messages.conversationMessages('42');
      expect(thread.data.items.single.string('content'), 'example');
      expect(calls.last.path, '/api/im/conversations/42/messages');
    });

    test(
      'accepts legacy messages without masking malformed primary lists',
      () async {
        data['messages'] = [
          {'msg_id': 19},
        ];
        final result = await client.messages.conversationMessages('42');
        expect(result.data.items.single.integer('msg_id'), 19);
        data['message_list'] = 'invalid';
        await expectLater(
          client.messages.conversationMessages('42'),
          throwsA(isA<OttohubFormatException>()),
        );
      },
    );
  });
}
