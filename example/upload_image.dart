import 'dart:io';

import 'package:ottohub_sdk_dart/ottohub_sdk_dart.dart';

Future<void> main(List<String> arguments) async {
  if (arguments.length != 1) {
    stderr.writeln('Usage: dart run example/upload_image.dart <image path>');
    exitCode = 64;
    return;
  }
  final token = Platform.environment['OTTOHUB_TOKEN'];
  if (token == null || token.trim().isEmpty) {
    stderr.writeln('Set OTTOHUB_TOKEN to a valid main-site token.');
    exitCode = 64;
    return;
  }

  final file = File(arguments.single);
  final extension = file.path.split('.').last.toLowerCase();
  final contentType = switch (extension) {
    'jpg' || 'jpeg' => 'image/jpeg',
    'png' => 'image/png',
    'gif' => 'image/gif',
    'webp' => 'image/webp',
    _ => throw ArgumentError('Choose a JPEG, PNG, GIF, or WebP image.'),
  };

  final client = OttohubClient(
    token: token,
    options: OttohubOptions(
      requestTimeout: const Duration(seconds: 20),
      uploadTimeout: const Duration(minutes: 2),
      retryPolicy: const RetryPolicy.none(),
    ),
  );

  try {
    final response = await client.uploads.uploadImage(
      bytes: file.openRead(),
      contentLength: await file.length(),
      contentType: contentType,
    );
    final imageUrl = response.data.string('image_url');
    if (imageUrl == null || imageUrl.isEmpty) {
      throw const OttohubFormatException('The upload returned no image_url.');
    }
    stdout.writeln(imageUrl);
  } finally {
    client.close();
  }
}
