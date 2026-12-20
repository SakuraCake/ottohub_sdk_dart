// ignore_for_file: avoid_print

import 'package:ottohub_sdk_dart/ottohub_sdk_dart.dart';

Future<void> main() async {
  final client = OttohubClient(
    options: OttohubOptions(
      requestTimeout: const Duration(seconds: 20),
      retryPolicy: const RetryPolicy.none(),
    ),
  );

  try {
    final response = await client.videos.listNew(limit: 10, type: 2);
    for (final video in response.data.items) {
      print('${video.id}: ${video.title}');
    }
  } finally {
    client.close();
  }
}
