import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:ottohub_sdk_dart/ottohub_sdk_dart.dart';
import 'package:test/test.dart';

OttohubClient client({bool? hide}) {
  final mock = MockClient((req) async {
    final data = switch (req.url.path) {
      '/api/following/active/9' => {
        'user_list': [
          {'uid': 42, 'experience': '500', 'honour': '吉吉国民'},
        ],
      },
      '/api/following/timeline/42' => {
        'timeline_list': [
          {
            'uid': 42,
            'bid': 9,
            'content': '吉吉国民',
            'honour': '摄影师, 吉吉国民，吉吉国民代表',
            'child_comments': [
              {
                'honour': ['A', '吉吉国民', 'B'],
              },
            ],
          },
        ],
      },
      '/api/profile' => {'uid': 9, 'experience': 81234, 'honour': '吉吉国民,画师'},
      _ => throw StateError(req.url.path),
    };
    return http.Response.bytes(
      utf8.encode(jsonEncode({'status': 'success', 'data': data})),
      200,
    );
  });
  final api = OttohubClient(
    token: 'test',
    options: hide == null
        ? OttohubOptions(
            requestTimeout: const Duration(seconds: 2),
            retryPolicy: const RetryPolicy.none(),
            httpClient: mock,
          )
        : OttohubOptions(
            requestTimeout: const Duration(seconds: 2),
            retryPolicy: const RetryPolicy.none(),
            httpClient: mock,
            ignoreDefaultHonour: hide,
          ),
  );
  addTearDown(mock.close);
  addTearDown(api.close);
  return api;
}

void main() {
  test('honour filtering is per client, exact, recursive and leaves raw and content alone', () async {
    final api = client();
    final other = client(hide: false);
    final result = await api.auth.restoreSession();
    expect(result.data.honour, '画师');
    expect(result.data.userLevel, UserLevel.otto);
    expect((result.raw['data'] as Map)['honour'], '吉吉国民,画师');
    expect((await other.auth.restoreSession()).data.honour, '吉吉国民,画师');
    final user = (await api.following.activeUsers('9')).data.items.single;
    expect(user.userLevel, UserLevel.due);
    expect(user['honour'], '');
    final entry = (await api.following.timelineForUser(user.id!))
        .data
        .items
        .single;
    expect(entry['honour'], '摄影师,吉吉国民代表');
    expect(entry['content'], '吉吉国民');
    expect((entry.list('child_comments')!.first as Map)['honour'], ['A', 'B']);
    expect(
      (await other.following.activeUsers('9')).data.items.single['honour'],
      '吉吉国民',
    );
  });
  test('experience boundaries, missing value and top rank', () {
    expect(User({}).userLevel, isNull);
    expect(UserLevel.fromExperience(-1), UserLevel.zero);
    expect(UserLevel.otto.next, isNull);
    for (final tier in UserLevel.values) {
      expect(UserLevel.fromExperience(tier.minimum), tier);
      if (tier.next case final next?) {
        expect(UserLevel.fromExperience(next.minimum - 1), tier);
      }
    }
  });
}
