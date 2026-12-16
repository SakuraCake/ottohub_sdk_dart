import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import 'config.dart';
import 'exceptions.dart';
import 'models.dart';

typedef JsonDecoder<T> = T Function(Object? value);

class HttpEngine {
  HttpEngine(this.options);

  final OttohubOptions options;

  Future<ApiResponse<T>> request<T>({
    required Uri uri,
    required String method,
    required JsonDecoder<T> decode,
    Map<String, String> headers = const {},
    Object? body,
    bool formEncoded = false,
  }) async {
    final normalizedMethod = method.toUpperCase();
    final mayRetry = normalizedMethod == 'GET' || normalizedMethod == 'HEAD';
    final encodedBody = _encodeBody(body, formEncoded);
    final stopwatch = Stopwatch()..start();
    var attempt = 0;

    while (true) {
      final remaining = options.requestTimeout - stopwatch.elapsed;
      if (remaining <= Duration.zero) _throwTimeout();
      attempt++;

      late final http.Response response;
      try {
        response = await _send(
          uri: uri,
          method: normalizedMethod,
          headers: headers,
          encodedBody: encodedBody,
          formEncoded: formEncoded,
          timeout: remaining,
        ).timeout(remaining);
      } on TimeoutException {
        _throwTimeout();
      } on http.ClientException catch (error) {
        if (_canRetry(attempt, mayRetry) &&
            stopwatch.elapsed < options.requestTimeout) {
          await _waitBeforeRetry(attempt, const {}, stopwatch);
          continue;
        }
        throw OttohubTransportException('Request failed: $error');
      } on OttohubException {
        rethrow;
      } catch (error) {
        throw OttohubTransportException('Request failed: $error');
      }

      if (_shouldRetryStatus(
        response.statusCode,
        attempt: attempt,
        mayRetry: mayRetry,
      )) {
        await _waitBeforeRetry(attempt, response.headers, stopwatch);
        continue;
      }

      final decodedBody = _decodeBody(response.bodyBytes);
      final raw = decodedBody is Map
          ? asJsonObject(decodedBody)
          : <String, Object?>{'value': decodedBody};
      final apiStatus = raw['status']?.toString();
      final message = raw['message']?.toString();

      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw OttohubApiException(
          statusCode: response.statusCode,
          apiCode: _errorCode(raw),
          message: message ?? 'HTTP ${response.statusCode}',
          response: decodedBody,
        );
      }
      if (apiStatus == 'error' || raw['error'] != null) {
        throw OttohubApiException(
          statusCode: response.statusCode,
          apiCode: _errorCode(raw),
          message: message ?? raw['error']?.toString() ?? 'API request failed.',
          response: decodedBody,
        );
      }

      final data = decodedBody is Map && raw.containsKey('data')
          ? raw['data']
          : decodedBody;
      try {
        return ApiResponse<T>(
          statusCode: response.statusCode,
          status: apiStatus,
          data: decode(data),
          message: message,
          raw: raw,
        );
      } on FormatException catch (error) {
        throw OttohubFormatException(error.message.toString());
      } on TypeError catch (error) {
        throw OttohubFormatException(
          'The server response does not match the expected JSON types: $error',
        );
      }
    }
  }

  Future<http.Response> upload({
    required Uri uri,
    required Stream<List<int>> bytes,
    required int contentLength,
    required String contentType,
    Map<String, String> headers = const {},
  }) async {
    final request = http.StreamedRequest('PUT', uri)
      ..contentLength = contentLength
      ..headers.addAll(headers)
      ..headers.putIfAbsent('Content-Type', () => contentType);
    final stopwatch = Stopwatch()..start();
    final iterator = StreamIterator<List<int>>(bytes);

    try {
      final sendFuture = options.httpTransport.send(request);
      while (await iterator.moveNext().timeout(_remaining(stopwatch))) {
        request.sink.add(iterator.current);
      }
      await request.sink.close();
      final response = await sendFuture.timeout(_remaining(stopwatch));
      final body = await response.stream.toBytes().timeout(
        _remaining(stopwatch),
      );
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw OttohubApiException(
          statusCode: response.statusCode,
          message: utf8.decode(body, allowMalformed: true),
          response: body,
        );
      }
      return http.Response.bytes(
        body,
        response.statusCode,
        headers: response.headers,
        request: response.request,
        reasonPhrase: response.reasonPhrase,
      );
    } on TimeoutException {
      await iterator.cancel();
      await request.sink.close();
      throw OttohubTimeoutException(
        'Upload timed out after ${options.requestTimeout}.',
      );
    } on OttohubException {
      rethrow;
    } catch (error) {
      await iterator.cancel();
      await request.sink.close();
      throw OttohubTransportException('Upload failed: $error');
    }
  }

  Future<http.Response> _send({
    required Uri uri,
    required String method,
    required Map<String, String> headers,
    required String? encodedBody,
    required bool formEncoded,
    required Duration timeout,
  }) async {
    final abortTrigger = Completer<void>();
    final request = http.AbortableRequest(
      method,
      uri,
      abortTrigger: abortTrigger.future,
    );
    request.headers.addAll(headers);
    request.headers.putIfAbsent('User-Agent', () => options.userAgent);
    if (encodedBody != null) {
      request
        ..headers.putIfAbsent(
          'Content-Type',
          () =>
              headers['Content-Type'] ??
              (formEncoded
                  ? 'application/x-www-form-urlencoded'
                  : 'application/json'),
        )
        ..body = encodedBody;
    }

    try {
      final streamed = await options.httpTransport
          .send(request)
          .timeout(timeout);
      final bytes = await streamed.stream.toBytes().timeout(timeout);
      return http.Response.bytes(
        bytes,
        streamed.statusCode,
        headers: streamed.headers,
        request: streamed.request,
        reasonPhrase: streamed.reasonPhrase,
      );
    } on TimeoutException {
      if (!abortTrigger.isCompleted) abortTrigger.complete();
      rethrow;
    }
  }

  String? _encodeBody(Object? body, bool formEncoded) {
    if (body == null) return null;
    if (!formEncoded) return jsonEncode(body);
    final fields = (body as Map).map(
      (key, value) => MapEntry(key.toString(), value.toString()),
    );
    return Uri(queryParameters: fields).query;
  }

  Object? _decodeBody(Uint8List body) {
    if (body.isEmpty) return <String, Object?>{};
    try {
      return jsonDecode(utf8.decode(body));
    } on FormatException catch (error) {
      throw OttohubFormatException(
        'The server returned invalid JSON: ${error.message}',
      );
    }
  }

  String? _errorCode(JsonObject response) =>
      response['code']?.toString() ?? response['error_code']?.toString();

  bool _shouldRetryStatus(
    int statusCode, {
    required int attempt,
    required bool mayRetry,
  }) =>
      _canRetry(attempt, mayRetry) &&
      options.retryPolicy.retryableStatusCodes.contains(statusCode);

  bool _canRetry(int attempt, bool mayRetry) {
    final policy = options.retryPolicy;
    return attempt < policy.maxAttempts &&
        (mayRetry || policy.retryUnsafeRequests);
  }

  Duration _remaining(Stopwatch stopwatch) {
    final remaining = options.requestTimeout - stopwatch.elapsed;
    if (remaining <= Duration.zero) _throwTimeout();
    return remaining;
  }

  Duration _retryAfter(Map<String, String> headers) {
    final value = headers.entries
        .firstWhere(
          (entry) => entry.key.toLowerCase() == 'retry-after',
          orElse: () => const MapEntry('', ''),
        )
        .value;
    final seconds = int.tryParse(value.trim());
    if (seconds == null || seconds <= 0) return Duration.zero;
    return Duration(seconds: seconds);
  }

  Future<void> _waitBeforeRetry(
    int attempt,
    Map<String, String> responseHeaders,
    Stopwatch stopwatch,
  ) async {
    final policyDelay = options.retryPolicy.delayForAttempt(attempt);
    final retryAfter = _retryAfter(responseHeaders);
    final delay = retryAfter > policyDelay ? retryAfter : policyDelay;
    final remaining = _remaining(stopwatch);
    if (delay >= remaining) {
      await Future<void>.delayed(remaining);
      _throwTimeout();
    }
    if (delay > Duration.zero) await Future<void>.delayed(delay);
  }

  Never _throwTimeout() => throw OttohubTimeoutException(
    'Request timed out after ${options.requestTimeout}.',
  );
}
