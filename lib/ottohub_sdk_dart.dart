/// Strongly typed, cross-platform client for OTTOhub APIs.
///
/// Create an `OttohubClient` with an explicit request timeout and retry policy.
/// Service properties expose typed endpoints for videos, posts, messaging, and
/// other OTTOhub features. Most calls return an `ApiResponse` with a decoded
/// `data` field and the original response envelope in `raw`.
library;

export 'src/client.dart';
export 'src/cancellation.dart';
export 'src/config.dart';
export 'src/error_reporting.dart';
export 'src/exceptions.dart';
export 'src/models.dart';
export 'src/markdown_text.dart';
export 'src/pagination.dart';
export 'src/response_cache.dart';
export 'src/transport.dart';
