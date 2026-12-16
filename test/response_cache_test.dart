import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:ottohub_sdk_dart/ottohub_sdk_dart.dart';
import 'package:test/test.dart';

void main() {
  group('MemoryOttohubResponseCache', () {
    test(
      'enforces entry and byte budgets with least-recently-used eviction',
      () {
        final cache = MemoryOttohubResponseCache(
          maxAge: const Duration(minutes: 1),
          maxEntries: 2,
          maxBytes: 32,
        );
        final response = http.Response('1234', 200);

        cache.write('first', response);
        cache.write('second', response);
        expect(cache.read('first'), isNotNull);
        cache.write('third', response);

        expect(cache.read('second'), isNull);
        expect(cache.read('first'), isNotNull);
        expect(cache.read('third'), isNotNull);

        cache.write('too-large', http.Response('x' * 64, 200));
        expect(cache.read('too-large'), isNull);
      },
    );

    test('stores immutable copies without retaining a request URI', () {
      final cache = MemoryOttohubResponseCache(
        maxAge: const Duration(minutes: 1),
        maxEntries: 2,
        maxBytes: 128,
      );
      final originalBytes = Uint8List.fromList([1, 2, 3]);
      final originalHeaders = <String, String>{'content-type': 'image/png'};
      final request = http.Request(
        'GET',
        Uri.https('api.example.test', '/items', {'token': 'secret'}),
      );
      final response = http.Response.bytes(
        originalBytes,
        200,
        headers: originalHeaders,
        request: request,
      );

      cache.write('opaque-hash', response);
      originalBytes[0] = 9;
      originalHeaders['content-type'] = 'text/plain';
      final cached = cache.read('opaque-hash')!;

      expect(cached.bodyBytes, [1, 2, 3]);
      expect(cached.headers['content-type'], 'image/png');
      expect(cached.request, isNull);
      expect(() => cached.bodyBytes[0] = 4, throwsUnsupportedError);
      expect(
        () => cached.headers['content-type'] = 'text/plain',
        throwsUnsupportedError,
      );
    });

    test('honors server max-age, Age, and no-cache directives', () {
      final cache = MemoryOttohubResponseCache(
        maxAge: const Duration(minutes: 5),
        maxEntries: 5,
        maxBytes: 1024,
      );

      cache.write(
        'freshness-limit',
        http.Response(
          'body',
          200,
          headers: {'cache-control': 'max-age=60', 'age': '61'},
        ),
      );
      cache.write(
        'must-revalidate',
        http.Response(
          'body',
          200,
          headers: {'cache-control': 'no-cache', 'etag': '"v1"'},
        ),
      );

      expect(cache.read('freshness-limit'), isNull);
      expect(cache.read('must-revalidate'), isNull);
      expect(cache.readStale('must-revalidate'), isNotNull);
    });

    test('honors Expires when a response has no max-age directive', () {
      final cache = MemoryOttohubResponseCache(
        maxAge: const Duration(minutes: 5),
        maxEntries: 5,
        maxBytes: 1024,
      );

      cache.write(
        'expired',
        http.Response(
          'body',
          200,
          headers: {'expires': 'Wed, 21 Oct 2015 07:28:00 GMT'},
        ),
      );

      expect(cache.read('expired'), isNull);
    });
  });
}
