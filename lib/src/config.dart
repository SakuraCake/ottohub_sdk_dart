import 'package:http/http.dart' as http;
import 'package:web_socket_channel/web_socket_channel.dart';

import 'error_reporting.dart';
import 'response_cache.dart';
import 'transport.dart';

/// Creates one idempotency key for an unsafe request before its first attempt.
typedef OttohubIdempotencyKeyProvider = String? Function({
  required String method,
  required Uri uri,
});

/// Controls validation of API response object and list shapes.
enum JsonParsingMode {
  /// Rejects missing or incorrectly typed response fields.
  strict,

  /// Converts common scalar mismatches and skips malformed list entries.
  lenient,
}

/// Controls which requests may be retried after a transient failure.
class RetryPolicy {
  /// Creates a retry policy.
  const RetryPolicy({
    required this.maxAttempts,
    this.initialDelay = Duration.zero,
    this.multiplier = 2,
    this.retryableStatusCodes = const {408, 429, 500, 502, 503, 504, 524},
    this.retryUnsafeRequests = false,
  }) : assert(maxAttempts >= 1),
       assert(multiplier >= 1);

  /// A policy that performs each request once.
  const RetryPolicy.none()
    : maxAttempts = 1,
      initialDelay = Duration.zero,
      multiplier = 1,
      retryableStatusCodes = const {},
      retryUnsafeRequests = false;

  /// Maximum total attempts, including the initial request.
  final int maxAttempts;

  /// Delay before the first retry.
  final Duration initialDelay;

  /// Multiplier applied to the delay after every retry.
  final num multiplier;

  /// HTTP response codes considered transient.
  final Set<int> retryableStatusCodes;

  /// Whether methods other than GET and HEAD may be retried.
  final bool retryUnsafeRequests;

  Duration delayForAttempt(int attempt) {
    final factor = _integerPower(multiplier, attempt - 1);
    return Duration(
      microseconds: (initialDelay.inMicroseconds * factor).round(),
    );
  }

  double _integerPower(num base, int exponent) {
    var result = 1.0;
    for (var index = 0; index < exponent; index++) {
      result *= base;
    }
    return result;
  }
}

/// Creates a WebSocket channel for the given URI.
typedef WebSocketConnector = WebSocketChannel Function(Uri uri);

/// Required runtime configuration for [OttohubClient].
class OttohubOptions {
  /// Creates client options. Timeout and retry behavior must be explicit.
  OttohubOptions({
    required this.requestTimeout,
    Duration? uploadTimeout,
    required this.retryPolicy,
    this.maxResponseBytes = 32 * 1024 * 1024,
    Uri? apiBaseUri,
    Uri? chatBaseUri,
    Uri? downloadBaseUri,
    Uri? liveBaseUri,

    /// A caller-owned client that remains open after [OttohubClient.close].
    http.Client? httpClient,

    /// An SDK-managed transport that is closed by [OttohubClient.close].
    OttohubHttpTransport? httpTransport,
    WebSocketConnector? webSocketConnector,
    this.responseCache,
    this.ignoreDefaultHonour = true,
    this.errorLogger,
    this.errorHandler,
    this.idempotencyKeyProvider,
    this.jsonParsingMode = JsonParsingMode.lenient,
    this.userAgent = 'ottohub_sdk_dart/1.2.0',
  }) : uploadTimeout = uploadTimeout ?? requestTimeout,
       apiBaseUri = apiBaseUri ?? Uri.https('api.ottohub.cn', ''),
       chatBaseUri = chatBaseUri ?? Uri.https('api-chat.ottohub.cn', ''),
       downloadBaseUri =
           downloadBaseUri ?? Uri.https('download.ottohub.cn', ''),
       liveBaseUri = liveBaseUri ?? Uri.https('otoo.live', ''),
       httpTransport = _resolveTransport(httpClient, httpTransport),
       webSocketConnector = webSocketConnector ?? WebSocketChannel.connect {
    if (requestTimeout <= Duration.zero) {
      throw ArgumentError.value(requestTimeout, 'requestTimeout');
    }
    if (this.uploadTimeout <= Duration.zero) {
      throw ArgumentError.value(uploadTimeout, 'uploadTimeout');
    }
    if (maxResponseBytes <= 0) {
      throw ArgumentError.value(maxResponseBytes, 'maxResponseBytes');
    }
    _validateBaseUri(this.apiBaseUri, 'apiBaseUri');
    _validateBaseUri(this.chatBaseUri, 'chatBaseUri');
    _validateBaseUri(this.downloadBaseUri, 'downloadBaseUri');
    _validateBaseUri(this.liveBaseUri, 'liveBaseUri');
  }

  /// Main API base URI.
  final Uri apiBaseUri;

  /// Chat REST API base URI.
  final Uri chatBaseUri;

  /// Download center API base URI.
  final Uri downloadBaseUri;

  /// OTTOhub live site API base URI.
  final Uri liveBaseUri;

  /// Request timeout, required at initialization.
  final Duration requestTimeout;

  /// Time budget per multipart image or presigned file transfer.
  /// Defaults to [requestTimeout] for existing clients.
  final Duration uploadTimeout;

  /// Maximum body bytes read from an API or upload response. Defaults to 32 MiB.
  final int maxResponseBytes;

  /// Retry policy, required at initialization.
  final RetryPolicy retryPolicy;

  /// Validation mode for typed JSON model fields and paged response shapes.
  final JsonParsingMode jsonParsingMode;

  /// HTTP transport used for API requests and uploads.
  final OttohubHttpTransport httpTransport;

  /// Optional cache for successful GET responses. Use one cache per client.
  final OttohubResponseCache? responseCache;

  /// Hide the universal 吉吉国民 title in decoded API data.
  /// Raw responses and outgoing profile edits retain the original values.
  final bool ignoreDefaultHonour;

  /// Optional callback for recording each failed or retryable request attempt.
  final OttohubErrorLogger? errorLogger;

  /// Optional callback invoked before a request error is rethrown.
  final OttohubErrorHandler? errorHandler;

  /// Supplies a key when unsafe retries are enabled.
  ///
  /// Unsafe requests are retried only when this callback returns a non-empty
  /// key. The remote endpoint must honor `Idempotency-Key` for deduplication.
  final OttohubIdempotencyKeyProvider? idempotencyKeyProvider;

  /// WebSocket connection factory, replaceable for custom transports.
  final WebSocketConnector webSocketConnector;

  /// Value sent as the User-Agent header.
  final String userAgent;

  static OttohubHttpTransport _resolveTransport(
    http.Client? client,
    OttohubHttpTransport? transport,
  ) {
    if (client != null && transport != null) {
      throw ArgumentError(
        'Provide either httpClient or httpTransport, not both.',
      );
    }
    if (transport != null) return transport;
    final resolvedClient = client ?? http.Client();
    return PackageHttpTransport(resolvedClient, closeClient: client == null);
  }

  static void _validateBaseUri(Uri uri, String name) {
    if (!uri.hasScheme || !uri.hasAuthority) {
      throw ArgumentError.value(uri, name, 'Must be an absolute URI.');
    }
  }
}
