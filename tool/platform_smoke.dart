import 'package:ottohub_sdk_dart/ottohub_sdk_dart.dart';

void main() {
  final client = OttohubClient(
    options: OttohubOptions(
      requestTimeout: const Duration(seconds: 10),
      retryPolicy: const RetryPolicy.none(),
    ),
  );
  client.close();
}
