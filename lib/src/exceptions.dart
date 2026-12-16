import 'cancellation.dart';

/// Base class for SDK request and response failures.
sealed class OttohubException implements Exception {
  /// Creates an exception with a readable message.
  const OttohubException(this.message);

  /// Human-readable failure description.
  final String message;

  @override
  String toString() => '$runtimeType: $message';
}

/// An HTTP or OTTOhub API error response.
class OttohubApiException extends OttohubException {
  /// Creates an API exception.
  const OttohubApiException({
    required this.statusCode,
    required String message,
    this.apiCode,
    this.response,
  }) : super(message);

  /// HTTP status code.
  final int statusCode;

  /// Server error code, when present.
  final String? apiCode;

  /// Original decoded response, when available.
  final Object? response;
}

/// A response could not be decoded as the expected JSON shape.
class OttohubFormatException extends OttohubException {
  /// Creates a response format exception.
  const OttohubFormatException(super.message);
}

/// A transport failure occurred while sending a request or reading a response.
class OttohubTransportException extends OttohubException {
  /// Creates a transport exception.
  const OttohubTransportException(super.message);
}

/// An HTTP response exceeded the configured body size limit.
class OttohubResponseTooLargeException extends OttohubException {
  /// Creates an exception for the configured limit in bytes.
  OttohubResponseTooLargeException(this.maxResponseBytes)
    : super('Response body exceeded the $maxResponseBytes-byte limit.');

  /// The configured response body size limit in bytes.
  final int maxResponseBytes;
}

/// A request did not complete before the configured timeout.
class OttohubTimeoutException extends OttohubException {
  /// Creates a timeout exception.
  const OttohubTimeoutException(super.message);
}

/// A request was cancelled through an [OttohubCancellationToken].
class OttohubCancelledException extends OttohubException {
  /// Creates a cancellation exception.
  const OttohubCancelledException([super.message = 'Request was cancelled.']);
}
