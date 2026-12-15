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
    var attempt = 0;

    while (true) {
      attempt++;
      try {
        final response = await _send(
          uri: uri,
          method: normalizedMethod,
          headers: headers,
          body: body,
          formEncoded: formEncoded,
        );

        if (_shouldRetryStatus(
          response.statusCode,
          attempt: attempt,
          mayRetry: mayRetry,
        )) {
          await _waitBeforeRetry(attempt);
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
            message:
                message ?? raw['error']?.toString() ?? 'API request failed.',
            response: decodedBody,
          );
        }

        final data = decodedBody is Map && raw.containsKey('data')
            ? raw['data']
            : decodedBody;
        return ApiResponse<T>(
          statusCode: response.statusCode,
          status: apiStatus,
          data: decode(data),
          message: message,
          raw: raw,
        );
      } on OttohubApiException catch (error) {
        if (_shouldRetryStatus(
          error.statusCode,
          attempt: attempt,
          mayRetry: mayRetry,
        )) {
          await _waitBeforeRetry(attempt);
          continue;
        }
        rethrow;
      } on TimeoutException {
        if (_canRetry(attempt, mayRetry)) {
          await _waitBeforeRetry(attempt);
          continue;
        }
        throw OttohubTimeoutException(
          'Request timed out after ${options.requestTimeout}.',
        );
      } on FormatException catch (error) {
        throw OttohubFormatException(error.message.toString());
      } on TypeError catch (error) {
        throw OttohubFormatException(
          'The server response does not match the expected JSON types: $error',
        );
      } on OttohubException {
        rethrow;
      } catch (error) {
        if (_canRetry(attempt, mayRetry)) {
          await _waitBeforeRetry(attempt);
          continue;
        }
        throw OttohubTransportException('Request failed: $error');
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
    try {
      final sendFuture = options.httpTransport
          .send(request)
          .timeout(options.requestTimeout);
      await request.sink.addStream(bytes).timeout(options.requestTimeout);
      await request.sink.close();
      final response = await sendFuture.timeout(options.requestTimeout);
      final body = await response.stream.toBytes().timeout(
        options.requestTimeout,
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
      throw OttohubTimeoutException(
        'Upload timed out after ${options.requestTimeout}.',
      );
    } on OttohubException {
      rethrow;
    } catch (error) {
      throw OttohubTransportException('Upload failed: $error');
    }
  }

  Future<http.Response> _send({
    required Uri uri,
    required String method,
    required Map<String, String> headers,
    required Object? body,
    required bool formEncoded,
  }) async {
    final request = http.Request(method, uri);
    request.headers.addAll(headers);
    request.headers.putIfAbsent('User-Agent', () => options.userAgent);
    if (body != null) {
      if (formEncoded) {
        final fields = (body as Map).map(
          (key, value) => MapEntry(key.toString(), value.toString()),
        );
        request
          ..headers.putIfAbsent(
            'Content-Type',
            () => 'application/x-www-form-urlencoded',
          )
          ..bodyFields = fields;
      } else {
        request
          ..headers.putIfAbsent('Content-Type', () => 'application/json')
          ..body = jsonEncode(body);
      }
    }
    final streamed = await options.httpTransport
        .send(request)
        .timeout(options.requestTimeout);
    final bytes = await streamed.stream.toBytes().timeout(
      options.requestTimeout,
    );
    return http.Response.bytes(
      bytes,
      streamed.statusCode,
      headers: streamed.headers,
      request: streamed.request,
      reasonPhrase: streamed.reasonPhrase,
    );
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

  Future<void> _waitBeforeRetry(int attempt) async {
    final delay = options.retryPolicy.delayForAttempt(attempt);
    if (delay > Duration.zero) await Future<void>.delayed(delay);
  }
}
