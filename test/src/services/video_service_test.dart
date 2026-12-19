import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:ottohub_sdk_dart/ottohub_sdk_dart.dart';
import 'package:test/test.dart';

void main() {
  group('Video creator drafts', () {
    late OttohubClient client;
    late Map<String, Object> payload;
    setUp(() {
      client = OttohubClient(
        token: 'example',
        options: OttohubOptions(
          requestTimeout: const Duration(seconds: 2),
          jsonParsingMode: JsonParsingMode.strict,
          retryPolicy: const RetryPolicy.none(),
          httpClient: MockClient((request) async {
            expect(request.method, 'GET');
            expect(request.url.path, '/api/video/draft');
            return http.Response(jsonEncode(payload), 200);
          }),
        ),
      );
      addTearDown(client.close);
    });
    test('accepts a single draft in the web envelope', () async {
      payload = {
        'status': 'success',
        'data': {'draft_id': 21, 'title': 'demo', 'intro': 'text'},
      };
      final draft = (await client.videos.drafts()).data.items.single;
      expect(draft.integer('draft_id'), 21);
      expect(draft.string('title'), 'demo');
    });
    test('retains legacy pagination and strict errors', () async {
      payload = {
        'draft_list': [
          {'draft_id': 22},
          {'draft_id': 21},
        ],
        'total_count': 4,
      };
      final page = (await client.videos.drafts()).data;
      expect(page.items, hasLength(2));
      expect(page.totalCount, 4);
      payload = {'unexpected': []};
      await expectLater(
        client.videos.drafts(),
        throwsA(isA<OttohubFormatException>()),
      );
    });
    test(
      'does not turn a missing draft into a blank editable record',
      () async {
        payload = {'status': 'error', 'message': 'draft_not_found'};
        await expectLater(
          client.videos.drafts(),
          throwsA(
            isA<OttohubApiException>().having(
              (e) => e.message,
              'message',
              'draft_not_found',
            ),
          ),
        );
      },
    );
  });
}
