import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:http/http.dart' as http;

import 'config.dart';
import 'cancellation.dart';
import 'error_reporting.dart';
import 'exceptions.dart';
import 'models.dart';
import 'response_cache.dart';

/// Converts the decoded response payload into the requested result type.
typedef JsonDecoder<T> = T Function(Object? value);

/// A one-shot file upload. Its stream cannot be replayed after a failure.
typedef ImageForm = ({String token, http.MultipartFile image});

/// Executes API requests and uploads for an SDK client.
class HttpEngine {
  /// Creates an engine using the supplied request and transport options.
  HttpEngine(this.options);

  /// Configuration shared by API requests and storage transfers.
  final OttohubOptions options;
  int _cacheGeneration = 0;
  int _activeMutations = 0;

  /// Clears cached responses and prevents older requests from caching results.
  void invalidateCache() {
    _cacheGeneration++;
    options.responseCache?.clear();
  }

  /// Sends an API request and converts its payload with [decode].
  ///
  /// Uses the configured retry and timeout policies. [cacheResponse] controls
  /// cache eligibility for this request.
  Future<ApiResponse<T>> request<T>({
    required Uri uri,
    required String method,
    required JsonDecoder<T> decode,
    Map<String, String> headers = const {},
    Object? body,
    bool formEncoded = false,
    bool cacheResponse = true,
    OttohubCancellationToken? cancellationToken,
  }) async {
    final normalizedMethod = method.toUpperCase();
    final isSafeMethod =
        normalizedMethod == 'GET' || normalizedMethod == 'HEAD';
    final policy = options.retryPolicy;
    final imageForm = body is ImageForm ? body : null;
    final budget = imageForm == null
        ? options.requestTimeout
        : options.uploadTimeout;
    final idempotencyKey =
        !isSafeMethod && imageForm == null && policy.retryUnsafeRequests
        ? options.idempotencyKeyProvider?.call(
            method: normalizedMethod,
            uri: redactErrorUri(uri),
          )
        : null;
    final canRetryUnsafe =
        policy.retryUnsafeRequests &&
        idempotencyKey != null &&
        idempotencyKey.isNotEmpty;
    final mayRetry = isSafeMethod || canRetryUnsafe;
    final requestHeaders = <String, String>{
      'user-agent': options.userAgent,
      for (final entry in headers.entries) entry.key.toLowerCase(): entry.value,
      if (canRetryUnsafe) 'idempotency-key': idempotencyKey,
    };
    final encodedBody = imageForm == null
        ? _encodeBody(body, formEncoded)
        : null;
    final stopwatch = Stopwatch()..start();
    final cache = options.responseCache;
    final canCache =
        cacheResponse &&
        normalizedMethod == 'GET' &&
        body == null &&
        cache != null &&
        _activeMutations == 0;
    final cacheGeneration = _cacheGeneration;
    final cacheKey = canCache ? _cacheKey(uri, requestHeaders) : null;
    http.Response? cachedResponse;
    http.Response? staleResponse;
    var invalidatesCache = false;
    var attempt = 0;

    try {
      if (cancellationToken?.isCancelled ?? false) {
        throw const OttohubCancelledException();
      }
      // Invalidate before sending a mutation because the server may apply it
      // even when the response is lost or reports an error.
      if (!isSafeMethod && cache != null) {
        invalidatesCache = true;
        _activeMutations++;
        invalidateCache();
      }
      cachedResponse = cacheKey == null ? null : cache!.read(cacheKey);
      if (cachedResponse == null &&
          cacheKey != null &&
          cache is OttohubValidatingResponseCache) {
        staleResponse = cache.readStale(cacheKey);
      }
      http.Response? response = cachedResponse;
      if (response == null) {
        while (true) {
          if (cancellationToken?.isCancelled ?? false) {
            throw const OttohubCancelledException();
          }
          if (stopwatch.elapsed >= budget) _throwTimeout(budget);
          attempt++;

          try {
            final validationHeaders = <String, String>{...requestHeaders};
            final etag = staleResponse?.headers['etag'];
            final lastModified = staleResponse?.headers['last-modified'];
            if (etag != null) validationHeaders['if-none-match'] = etag;
            if (lastModified != null) {
              validationHeaders['if-modified-since'] = lastModified;
            }
            response = await _send(
              uri: uri,
              method: normalizedMethod,
              headers: validationHeaders,
              imageForm: imageForm,
              encodedBody: encodedBody,
              formEncoded: formEncoded,
              timeout: budget - stopwatch.elapsed,
              cancellationToken: cancellationToken,
            );
          } on http.ClientException catch (_, stackTrace) {
            if (cancellationToken?.isCancelled ?? false) {
              throw const OttohubCancelledException();
            }
            const transportError = OttohubTransportException(
              'HTTP request failed.',
            );
            final shouldRetry = _canRetry(attempt, mayRetry);
            if (shouldRetry) {
              await _reportError(
                method: normalizedMethod,
                uri: uri,
                attempt: attempt,
                willRetry: true,
                error: transportError,
                stackTrace: stackTrace,
              );
              await _waitBeforeRetry(
                attempt,
                const {},
                stopwatch,
                cancellationToken,
              );
              continue;
            }
            Error.throwWithStackTrace(transportError, stackTrace);
          }

          if (response.statusCode == 304 && staleResponse != null) {
            if (response.headers['cache-control']?.toLowerCase().contains(
                  'no-store',
                ) ??
                false) {
              invalidateCache();
            }
            response = _mergeNotModifiedResponse(staleResponse, response);
          }

          if (_shouldRetryStatus(
            response.statusCode,
            attempt: attempt,
            mayRetry: mayRetry,
          )) {
            await _reportError(
              method: normalizedMethod,
              uri: uri,
              attempt: attempt,
              willRetry: true,
              error: OttohubApiException(
                statusCode: response.statusCode,
                message: 'HTTP ${response.statusCode}',
              ),
              stackTrace: StackTrace.current,
            );
            await _waitBeforeRetry(
              attempt,
              response.headers,
              stopwatch,
              cancellationToken,
            );
            continue;
          }
          break;
        }
      }

      final completedResponse = response;
      final decodedBody = _decodeBody(completedResponse.bodyBytes);
      final raw = decodedBody is Map
          ? asJsonObject(decodedBody)
          : <String, Object?>{'value': decodedBody};
      final apiStatus = raw['status']?.toString();
      final message = raw['message']?.toString();

      if (completedResponse.statusCode < 200 ||
          completedResponse.statusCode >= 300) {
        throw OttohubApiException(
          statusCode: completedResponse.statusCode,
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
      final result = ApiResponse<T>(
        statusCode: completedResponse.statusCode,
        status: apiStatus,
        data: decode(options.ignoreDefaultHonour ? _filterHonours(data) : data),
        message: message,
        raw: raw,
      );
      if (cacheKey != null &&
          cachedResponse == null &&
          cacheGeneration == _cacheGeneration &&
          _isCacheable(
            uri,
            requestHeaders,
            completedResponse,
            supportsValidation: cache is OttohubValidatingResponseCache,
          )) {
        cache!.write(cacheKey, _cacheSnapshot(completedResponse));
      }
      return result;
    } on FormatException catch (error, stackTrace) {
      final formatError = OttohubFormatException(error.message.toString());
      await _reportError(
        method: normalizedMethod,
        uri: uri,
        attempt: attempt,
        willRetry: false,
        error: formatError,
        stackTrace: stackTrace,
      );
      throw formatError;
    } on TypeError catch (error, stackTrace) {
      const formatError = OttohubFormatException(
        'The server response does not match the expected JSON types.',
      );
      await _reportError(
        method: normalizedMethod,
        uri: uri,
        attempt: attempt,
        willRetry: false,
        error: formatError,
        stackTrace: stackTrace,
      );
      throw formatError;
    } on OttohubException catch (error, stackTrace) {
      await _reportError(
        method: normalizedMethod,
        uri: uri,
        attempt: attempt,
        willRetry: false,
        error: error,
        stackTrace: stackTrace,
      );
      rethrow;
    } on TimeoutException catch (_, stackTrace) {
      final timeoutError = OttohubTimeoutException(
        'Request timed out after $budget.',
      );
      await _reportError(
        method: normalizedMethod,
        uri: uri,
        attempt: attempt,
        willRetry: false,
        error: timeoutError,
        stackTrace: stackTrace,
      );
      throw timeoutError;
    } catch (_, stackTrace) {
      const transportError = OttohubTransportException('HTTP request failed.');
      await _reportError(
        method: normalizedMethod,
        uri: uri,
        attempt: attempt,
        willRetry: false,
        error: transportError,
        stackTrace: stackTrace,
      );
      Error.throwWithStackTrace(transportError, stackTrace);
    } finally {
      if (invalidatesCache) _activeMutations--;
    }
  }

  /// Streams [bytes] in a single PUT to a presigned storage [uri].
  ///
  /// The upload budget covers streaming the file and reading the response.
  /// The engine returns the bounded response body after a successful transfer.
  Future<http.Response> upload({
    required Uri uri,
    required Stream<List<int>> bytes,
    required int contentLength,
    required String contentType,
    Map<String, String> headers = const {},
    OttohubCancellationToken? cancellationToken,
  }) async {
    final abortTrigger = Completer<void>();
    cancellationToken?.whenCancelled.then((_) => _abort(abortTrigger));
    final request =
        http.AbortableStreamedRequest(
            'PUT',
            uri,
            abortTrigger: abortTrigger.future,
          )
          ..contentLength = contentLength
          ..headers.addAll(headers)
          ..headers.putIfAbsent('Content-Type', () => contentType);
    final stopwatch = Stopwatch()..start();
    final iterator = StreamIterator<List<int>>(bytes);

    Future<http.Response> sendAndRead() async {
      final sendFuture = options.httpTransport.send(request);
      unawaited(
        sendFuture.then<void>((_) {}, onError: (Object _, StackTrace _) {}),
      );
      while (await iterator.moveNext().timeout(
        _remaining(stopwatch, options.uploadTimeout),
      )) {
        request.sink.add(iterator.current);
      }
      unawaited(request.sink.close().catchError((Object _) {}));
      final response = await sendFuture.timeout(
        _remaining(stopwatch, options.uploadTimeout),
      );
      final body = await _readResponseBody(
        response.stream,
        maxBytes: options.maxResponseBytes,
        remaining: () => _remaining(stopwatch, options.uploadTimeout),
        abort: () => _abort(abortTrigger),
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
    }

    try {
      _activeMutations++;
      invalidateCache();
      if (cancellationToken?.isCancelled ?? false) {
        throw const OttohubCancelledException();
      }
      final response = cancellationToken == null
          ? await sendAndRead()
          : await Future.any([
              sendAndRead(),
              cancellationToken.whenCancelled.then<http.Response>((_) {
                throw const OttohubCancelledException();
              }),
            ]);
      invalidateCache();
      return response;
    } on TimeoutException catch (_, stackTrace) {
      _abort(abortTrigger);
      await iterator.cancel();
      _closeRequestSink(request);
      final timeoutError = OttohubTimeoutException(
        'Upload timed out after ${options.uploadTimeout}.',
      );
      await _reportError(
        method: 'PUT',
        uri: uri,
        attempt: 1,
        willRetry: false,
        error: timeoutError,
        stackTrace: stackTrace,
      );
      throw timeoutError;
    } on OttohubTimeoutException catch (error, stackTrace) {
      _abort(abortTrigger);
      await iterator.cancel();
      _closeRequestSink(request);
      await _reportError(
        method: 'PUT',
        uri: uri,
        attempt: 1,
        willRetry: false,
        error: error,
        stackTrace: stackTrace,
      );
      rethrow;
    } on OttohubCancelledException catch (error, stackTrace) {
      _abort(abortTrigger);
      await iterator.cancel();
      _closeRequestSink(request);
      await _reportError(
        method: 'PUT',
        uri: uri,
        attempt: 1,
        willRetry: false,
        error: error,
        stackTrace: stackTrace,
      );
      rethrow;
    } on OttohubException catch (error, stackTrace) {
      await _reportError(
        method: 'PUT',
        uri: uri,
        attempt: 1,
        willRetry: false,
        error: error,
        stackTrace: stackTrace,
      );
      rethrow;
    } catch (error, stackTrace) {
      _abort(abortTrigger);
      await iterator.cancel();
      _closeRequestSink(request);
      const transportError = OttohubTransportException('Upload failed.');
      await _reportError(
        method: 'PUT',
        uri: uri,
        attempt: 1,
        willRetry: false,
        error: transportError,
        stackTrace: stackTrace,
      );
      throw transportError;
    } finally {
      _activeMutations--;
    }
  }

  Future<http.Response> _send({
    required Uri uri,
    required String method,
    required Map<String, String> headers,
    required ImageForm? imageForm,
    required String? encodedBody,
    required bool formEncoded,
    required Duration timeout,
    OttohubCancellationToken? cancellationToken,
  }) async {
    if (cancellationToken?.isCancelled ?? false) {
      throw const OttohubCancelledException();
    }
    final abortTrigger = Completer<void>();
    cancellationToken?.whenCancelled.then((_) {
      if (!abortTrigger.isCompleted) abortTrigger.complete();
    });
    final http.BaseRequest request;
    if (imageForm != null) {
      request =
          http.AbortableMultipartRequest(
              method,
              uri,
              abortTrigger: abortTrigger.future,
            )
            ..followRedirects = false
            ..fields['token'] = imageForm.token
            ..files.add(imageForm.image);
    } else {
      final plain = http.AbortableRequest(
        method,
        uri,
        abortTrigger: abortTrigger.future,
      );
      plain.headers.addAll(headers);
      if (encodedBody != null) {
        plain.headers.putIfAbsent(
          'Content-Type',
          () => formEncoded
              ? 'application/x-www-form-urlencoded'
              : 'application/json',
        );
        plain.body = encodedBody;
      }
      request = plain;
    }
    request.headers.addAll(headers);
    request.headers.putIfAbsent('User-Agent', () => options.userAgent);

    final stopwatch = Stopwatch()..start();
    Future<http.Response> sendAndRead() async {
      final streamed = await options.httpTransport
          .send(request)
          .timeout(_remaining(stopwatch, timeout));
      final bytes = await _readResponseBody(
        streamed.stream,
        maxBytes: options.maxResponseBytes,
        remaining: () => _remaining(stopwatch, timeout),
        abort: () => _abort(abortTrigger),
      );
      return http.Response.bytes(
        bytes,
        streamed.statusCode,
        headers: streamed.headers,
        request: streamed.request,
        reasonPhrase: streamed.reasonPhrase,
      );
    }

    try {
      if (cancellationToken == null) return await sendAndRead();
      return await Future.any([
        sendAndRead(),
        cancellationToken.whenCancelled.then<http.Response>((_) {
          throw const OttohubCancelledException();
        }),
      ]);
    } on TimeoutException {
      if (!abortTrigger.isCompleted) abortTrigger.complete();
      rethrow;
    } on OttohubCancelledException {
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
    return attempt < policy.maxAttempts && mayRetry;
  }

  Duration _retryAfter(Map<String, String> headers) {
    final value = headers.entries
        .firstWhere(
          (entry) => entry.key.toLowerCase() == 'retry-after',
          orElse: () => const MapEntry('', ''),
        )
        .value;
    final seconds = int.tryParse(value.trim());
    if (seconds != null) {
      return seconds <= 0 ? Duration.zero : Duration(seconds: seconds);
    }
    final retryAt = _parseHttpDate(value.trim());
    if (retryAt == null) return Duration.zero;
    final delay = retryAt.difference(DateTime.now().toUtc());
    return delay.isNegative ? Duration.zero : delay;
  }

  Duration _remaining(Stopwatch stopwatch, Duration timeout) {
    final remaining = timeout - stopwatch.elapsed;
    if (remaining <= Duration.zero) {
      throw TimeoutException('Request timed out.', timeout);
    }
    return remaining;
  }

  DateTime? _parseHttpDate(String value) {
    const months = {
      'jan': 1,
      'feb': 2,
      'mar': 3,
      'apr': 4,
      'may': 5,
      'jun': 6,
      'jul': 7,
      'aug': 8,
      'sep': 9,
      'oct': 10,
      'nov': 11,
      'dec': 12,
    };
    final fixed = RegExp(
      r'^[A-Za-z]{3}, (\d{2}) ([A-Za-z]{3}) (\d{4}) (\d{2}):(\d{2}):(\d{2}) GMT$',
    ).firstMatch(value);
    final obsolete = RegExp(
      r'^[A-Za-z]+, (\d{2})-([A-Za-z]{3})-(\d{2}) (\d{2}):(\d{2}):(\d{2}) GMT$',
    ).firstMatch(value);
    final asctime = RegExp(
      r'^[A-Za-z]{3} ([A-Za-z]{3})\s+(\d{1,2}) (\d{2}):(\d{2}):(\d{2}) (\d{4})$',
    ).firstMatch(value);

    late final int year;
    late final int? month;
    late final int day;
    late final int hour;
    late final int minute;
    late final int second;
    if (fixed != null) {
      day = int.parse(fixed[1]!);
      month = months[fixed[2]!.toLowerCase()];
      year = int.parse(fixed[3]!);
      hour = int.parse(fixed[4]!);
      minute = int.parse(fixed[5]!);
      second = int.parse(fixed[6]!);
    } else if (obsolete != null) {
      day = int.parse(obsolete[1]!);
      month = months[obsolete[2]!.toLowerCase()];
      final shortYear = int.parse(obsolete[3]!);
      final currentYear = DateTime.now().toUtc().year;
      final candidateYear = (currentYear ~/ 100) * 100 + shortYear;
      year = candidateYear > currentYear + 50
          ? candidateYear - 100
          : candidateYear;
      hour = int.parse(obsolete[4]!);
      minute = int.parse(obsolete[5]!);
      second = int.parse(obsolete[6]!);
    } else if (asctime != null) {
      month = months[asctime[1]!.toLowerCase()];
      day = int.parse(asctime[2]!);
      hour = int.parse(asctime[3]!);
      minute = int.parse(asctime[4]!);
      second = int.parse(asctime[5]!);
      year = int.parse(asctime[6]!);
    } else {
      return null;
    }

    if (month == null) return null;
    final date = DateTime.utc(year, month, day, hour, minute, second);
    if (date.year != year ||
        date.month != month ||
        date.day != day ||
        date.hour != hour ||
        date.minute != minute ||
        date.second != second) {
      return null;
    }
    return date;
  }

  void _abort(Completer<void> abortTrigger) {
    if (!abortTrigger.isCompleted) abortTrigger.complete();
  }

  void _closeRequestSink(http.AbortableStreamedRequest request) {
    try {
      request.sink.close();
    } catch (_) {
      // Closing an already aborted sink should not mask the request result.
    }
  }

  String _cacheKey(Uri uri, Map<String, String> headers) {
    final normalizedHeaders = headers.entries.toList()
      ..sort(
        (left, right) =>
            left.key.toLowerCase().compareTo(right.key.toLowerCase()),
      );
    final material = jsonEncode([
      uri.toString(),
      for (final entry in normalizedHeaders)
        [entry.key.toLowerCase(), entry.value],
    ]);
    return sha256.convert(utf8.encode(material)).toString();
  }

  http.Response _cacheSnapshot(http.Response response) => http.Response.bytes(
    Uint8List.fromList(response.bodyBytes).asUnmodifiableView(),
    response.statusCode,
    headers: Map.unmodifiable(response.headers),
    reasonPhrase: response.reasonPhrase,
  );

  http.Response _mergeNotModifiedResponse(
    http.Response cached,
    http.Response validation,
  ) {
    final headers = {...cached.headers, ...validation.headers};
    if (!validation.headers.containsKey('date')) headers.remove('date');
    if (!validation.headers.containsKey('age')) headers.remove('age');
    headers['content-length'] = cached.bodyBytes.length.toString();
    return http.Response.bytes(
      Uint8List.fromList(cached.bodyBytes),
      cached.statusCode,
      headers: headers,
      reasonPhrase: cached.reasonPhrase,
    );
  }

  bool _isCacheable(
    Uri uri,
    Map<String, String> requestHeaders,
    http.Response response, {
    required bool supportsValidation,
  }) {
    if (response.statusCode < 200 || response.statusCode >= 300) return false;
    if (uri.path.toLowerCase().contains('presigned')) return false;
    if (redactErrorUri(uri) != uri) return false;
    if (requestHeaders.containsKey('authorization') ||
        requestHeaders.containsKey('cookie')) {
      return false;
    }
    final cacheControl = response.headers['cache-control']?.toLowerCase() ?? '';
    if (response.headers['vary']?.trim() == '*') return false;
    if (!supportsValidation &&
        RegExp(r'(?:^|,)\s*max-age\s*=\s*"?0"?(?:\s*,|$)')
            .hasMatch(cacheControl)) {
      return false;
    }
    return !cacheControl.split(',').any((directive) {
      final normalized = directive.trim();
      return normalized == 'no-store' ||
          (normalized == 'no-cache' && !supportsValidation);
    });
  }

  Future<void> _reportError({
    required String method,
    required Uri uri,
    required int attempt,
    required bool willRetry,
    required OttohubException error,
    required StackTrace stackTrace,
  }) async {
    final event = OttohubErrorEvent(
      method: method,
      uri: redactErrorUri(uri),
      attempt: attempt,
      willRetry: willRetry,
      errorType: error.runtimeType.toString(),
      message: _safeErrorMessage(error, uri),
      statusCode: error is OttohubApiException ? error.statusCode : null,
      apiCode: error is OttohubApiException
          ? error.apiCode ??
                switch (error.message) {
                  'system_error' ||
                  'error_color' ||
                  'error_mode' ||
                  'error_font_size' ||
                  'error_render' ||
                  'error_time' => error.message,
                  _ => null,
                }
          : null,
      stackTrace: stackTrace,
    );
    try {
      options.errorLogger?.call(event);
    } catch (_) {
      // Logging failures must not replace the request error.
    }
    try {
      await options.errorHandler?.call(event);
    } catch (_) {
      // Handler failures must not replace the request error.
    }
  }

  String _safeErrorMessage(OttohubException error, Uri uri) {
    if (error is OttohubApiException) {
      return 'HTTP ${error.statusCode} API response error.';
    }
    return error.message.replaceAll(
      uri.toString(),
      redactErrorUri(uri).toString(),
    );
  }

  Future<void> _waitBeforeRetry(
    int attempt,
    Map<String, String> responseHeaders,
    Stopwatch stopwatch,
    OttohubCancellationToken? cancellationToken,
  ) async {
    final policyDelay = options.retryPolicy.delayForAttempt(attempt);
    final retryAfter = _retryAfter(responseHeaders);
    final delay = retryAfter > policyDelay ? retryAfter : policyDelay;
    final remaining = _remaining(stopwatch, options.requestTimeout);
    if (delay >= remaining) {
      await _delayOrCancel(remaining, cancellationToken);
      _throwTimeout(options.requestTimeout);
    }
    if (delay > Duration.zero) {
      await _delayOrCancel(delay, cancellationToken);
    }
    if (cancellationToken?.isCancelled ?? false) {
      throw const OttohubCancelledException();
    }
  }

  Future<void> _delayOrCancel(
    Duration delay,
    OttohubCancellationToken? cancellationToken,
  ) async {
    if (cancellationToken == null) {
      await Future<void>.delayed(delay);
      return;
    }
    await Future.any<void>([
      Future<void>.delayed(delay),
      cancellationToken.whenCancelled.then<void>(
        (_) => throw const OttohubCancelledException(),
      ),
    ]);
  }

  Never _throwTimeout(Duration budget) =>
      throw OttohubTimeoutException('Request timed out after $budget.');
}

Future<Uint8List> _readResponseBody(
  Stream<List<int>> stream, {
  required int maxBytes,
  required Duration Function() remaining,
  required void Function() abort,
}) async {
  final iterator = StreamIterator<List<int>>(stream);
  final builder = BytesBuilder(copy: false);
  var completed = false;
  try {
    while (await iterator.moveNext().timeout(remaining())) {
      final chunk = iterator.current;
      if (chunk.length > maxBytes - builder.length) {
        abort();
        throw OttohubResponseTooLargeException(maxBytes);
      }
      builder.add(chunk);
    }
    completed = true;
    return builder.takeBytes();
  } finally {
    if (!completed) unawaited(iterator.cancel().catchError((Object _) {}));
  }
}

// Most responses have no honours. Copy only changed paths so callers can
// still inspect the exact server payload through ApiResponse.raw.
Object? _filterHonours(Object? node) {
  if (node is Map<String, Object?>) {
    Map<String, Object?>? copy;
    for (final entry in node.entries) {
      final value = entry.value;
      final next = entry.key == 'honour'
          ? _withoutDefaultTitle(value)
          : _filterHonours(value);
      if (!identical(next, value)) {
        (copy ??= Map.of(node))[entry.key] = next;
      }
    }
    return copy ?? node;
  }
  if (node is List<Object?>) {
    List<Object?>? copy;
    for (var i = 0; i < node.length; i++) {
      final next = _filterHonours(node[i]);
      if (!identical(next, node[i])) (copy ??= List.of(node))[i] = next;
    }
    return copy ?? node;
  }
  return node;
}

Object? _withoutDefaultTitle(Object? value) {
  const title = '吉吉国民';
  if (value is List<Object?>) {
    return [
      for (final tag in value)
        if (tag is! String || tag.trim() != title) _withoutDefaultTitle(tag),
    ];
  }
  if (value is! String || !value.contains(title)) return value;
  final tags = value.split(RegExp(r'[,，、|\n]')).map((s) => s.trim()).toList();
  if (!tags.contains(title)) return value;
  return tags.where((s) => s.isNotEmpty && s != title).join(',');
}
