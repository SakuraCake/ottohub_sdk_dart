// ignore_for_file: avoid_print

import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:ottohub_sdk_dart/ottohub_sdk_dart.dart';

Future<void> main() async {
  const videos = [
    {'vid': 3, 'title': 'Third video'},
    {'vid': 2, 'title': 'Second video'},
    {'vid': 1, 'title': 'First video'},
  ];

  final httpClient = MockClient((request) async {
    final query = request.url.queryParameters;
    final offset = int.parse(query['offset']!);
    final limit = int.parse(query['num']!);
    return http.Response(
      jsonEncode({
        'status': 'success',
        'data': {
          'video_list': videos.skip(offset).take(limit).toList(),
          'total_count': videos.length,
        },
      }),
      200,
    );
  });
  final client = OttohubClient(
    options: OttohubOptions(
      requestTimeout: const Duration(seconds: 5),
      retryPolicy: const RetryPolicy.none(),
      httpClient: httpClient,
    ),
  );
  final pager = client.videos.newPager(pageSize: 2, preloadThreshold: 1);

  try {
    await pager.loadNextPage();
    print(
      'Initial load: ${pager.items.map((video) => video.title).join(', ')}',
    );

    // Simulate scrolling to within one item of the end of the loaded list.
    await pager.loadIfNeeded(remainingItems: 1);
    print(
      'After scrolling: ${pager.items.map((video) => video.title).join(', ')}',
    );
    print('More pages: ${pager.hasMore}');

    await pager.refresh();
    print('Items after refresh: ${pager.items.length}');
  } finally {
    pager.dispose();
    client.close();
    // The application owns the HTTP client supplied through OttohubOptions.
    httpClient.close();
  }
}
