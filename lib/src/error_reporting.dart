import 'dart:async';

/// A redacted record for an SDK request failure or retryable response.
class OttohubErrorEvent {
  /// Creates an error event.
  const OttohubErrorEvent({
    required this.method,
    required this.uri,
    required this.attempt,
    required this.willRetry,
    required this.errorType,
    required this.message,
    this.statusCode,
    this.apiCode,
    required this.stackTrace,
  });

  /// HTTP method used by the request.
  final String method;

  /// Request URI with sensitive query values redacted.
  final Uri uri;

  /// One-based HTTP attempt number, or zero if sending has yet to start.
  final int attempt;

  /// Whether the SDK will make another attempt.
  final bool willRetry;

  /// Runtime type name of the normalized SDK exception.
  final String errorType;

  /// Error message with the full request URI redacted.
  final String message;

  /// HTTP status code when the failure came from an API response.
  final int? statusCode;

  /// API error code when the server returned one.
  final String? apiCode;

  /// Stack trace associated with the failure.
  final StackTrace stackTrace;
}

/// Synchronously records request errors, for example to a logger or telemetry.
typedef OttohubErrorLogger = void Function(OttohubErrorEvent event);

/// Handles a reported failure before the SDK retries or completes with an error.
///
/// The callback can update application state or report the error. Its own
/// failures are isolated so they do not replace the original SDK exception.
typedef OttohubErrorHandler = FutureOr<void> Function(OttohubErrorEvent event);

/// Redacts credential-like values from a request URI before exposing it.
///
/// This covers the URI's user information and recognized query names.
Uri redactErrorUri(Uri uri) {
  final query = uri.queryParametersAll;
  return uri.replace(
    userInfo: uri.userInfo.isEmpty ? null : 'REDACTED',
    queryParameters: query.isEmpty
        ? null
        : {
            for (final entry in query.entries)
              entry.key: _isSensitiveQueryKey(entry.key)
                  ? const ['[REDACTED]']
                  : entry.value,
          },
  );
}

bool _isSensitiveQueryKey(String key) {
  final normalized = key.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');
  return normalized.contains('token') ||
      normalized.contains('password') ||
      normalized == 'pw' ||
      normalized.contains('secret') ||
      normalized.contains('session') ||
      normalized.contains('cookie') ||
      normalized == 'jwt' ||
      normalized.contains('bearer') ||
      normalized.contains('signature') ||
      normalized.contains('credential') ||
      normalized.contains('authorization') ||
      normalized.contains('apikey') ||
      normalized.contains('accesskey');
}
