import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:ottohub_sdk_dart/ottohub_sdk_dart.dart';
import 'package:test/test.dart';

void main() {
  for (final key in ['timeline_list', 'content_list']) {
    test(
      'following.timeline reads $key, preserving mixed types and offset',
      () async {
        final mock = MockClient((req) async {
          expect(req.url.path, '/api/following/timeline');
          expect(req.url.queryParameters['offset'], '20');
          expect(req.url.queryParameters['num'], '2');
          return http.Response(
            jsonEncode({
              'status': 'success',
              'data': {
                key: [
                  {'content_type': 'blog', 'bid': 31},
                  {'content_type': 'video', 'vid': '31'},
                ],
                'total_count': 23,
              },
            }),
            200,
          );
        });
        final api = OttohubClient(
          options: OttohubOptions(
            requestTimeout: const Duration(seconds: 3),
            retryPolicy: const RetryPolicy.none(),
            httpClient: mock,
            jsonParsingMode: JsonParsingMode.strict,
          ),
        );
        addTearDown(mock.close);
        addTearDown(api.close);
        final page = (await api.following.timeline(offset: 20, limit: 2)).data;
        expect(page.items.first.string('bid'), '31');
        expect(page.items.last.string('vid'), '31');
        expect(page.totalCount, 23);
      },
    );
  }
}
