import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:ottohub_sdk_dart/ottohub_sdk_dart.dart';
import 'package:test/test.dart';

void main() {
  OttohubClient client(Future<http.Response> Function(http.Request) reply) {
    final transport = MockClient(reply);
    final api = OttohubClient(
      options: OttohubOptions(
        requestTimeout: const Duration(seconds: 4),
        retryPolicy: const RetryPolicy(
          maxAttempts: 3,
          initialDelay: Duration(milliseconds: 1),
        ),
        httpClient: transport,
      ),
      token: 'test-account',
    );
    addTearDown(transport.close);
    addTearDown(api.close);
    return api;
  }

  Future<ApiResponse<ApiObject>> upload(
    OttohubClient api, [
    OttohubCancellationToken? cancel,
  ]) => api.uploads.uploadImage(
    bytes: Stream.value([137, 80, 78, 71]),
    contentLength: 4,
    contentType: 'image/png',
    cancellationToken: cancel,
  );

  test('image upload uses the official file field and keeps the token out of the URI', () async {
    final api = client((req) async {
      expect(req.method, 'POST');
      expect(req.url.toString(), 'https://api.ottohub.cn/api/image/upload');
      expect(
        req.headers['content-type'],
        startsWith('multipart/form-data; boundary='),
      );
      final body = latin1.decode(req.bodyBytes);
      expect(body, contains('name="token"\r\n\r\ntest-account'));
      expect(body, contains('name="file_img"; filename="image.png"'));
      expect(body.toLowerCase(), contains('content-type: image/png'));
      expect(body, contains(latin1.decode([137, 80, 78, 71])));
      return http.Response(
        '{"status":"success","data":{"image_url":"https://img.test/a.png"}}',
        200,
      );
    });
    expect(
      (await upload(api)).data.string('image_url'),
      'https://img.test/a.png',
    );
  });

  test(
    'the deprecated upload helper still supports 1.1 JSON callers',
    () async {
      final api = client((req) async {
        expect(req.headers['content-type'], startsWith('application/json'));
        expect(jsonDecode(req.body), {
          'file_name': 'a.png',
          'token': 'test-account',
        });
        return http.Response('{"status":"success","data":{"id":1}}', 200);
      });
      // ignore: deprecated_member_use_from_same_package
      final response = await api.uploads.requestImageUpload({
        'file_name': 'a.png',
      });
      expect(response.data['id'], 1);
    },
  );

  test('file transfers have an independent time budget', () async {
    final transport = MockClient((request) async {
      await Future<void>.delayed(const Duration(milliseconds: 40));
      return http.Response('{"image_url":"https://img.test/slow.png"}', 200);
    });
    final api = OttohubClient(
      options: OttohubOptions(
        requestTimeout: const Duration(milliseconds: 5),
        uploadTimeout: const Duration(seconds: 3),
        retryPolicy: const RetryPolicy(
          maxAttempts: 1,
          initialDelay: Duration.zero,
        ),
        httpClient: transport,
      ),
      token: 'test-account',
    );
    addTearDown(transport.close);
    addTearDown(api.close);
    expect(
      (await upload(api)).data.string('image_url'),
      'https://img.test/slow.png',
    );
    await expectLater(
      api.following.followStatus('42'),
      throwsA(isA<OttohubTimeoutException>()),
    );
  });

  test('cancel before send, reject a missing account, never replay a streaming upload', () async {
    var attempts = 0;
    final api = client((req) async {
      attempts++;
      return http.Response('{"status":"error"}', 503);
    });
    await expectLater(
      upload(api, OttohubCancellationToken()..cancel()),
      throwsA(isA<OttohubCancelledException>()),
    );
    expect(attempts, 0);
    await expectLater(upload(api), throwsA(isA<OttohubApiException>()));
    expect(attempts, 1);
    api.token = null;
    expect(() => upload(api), throwsStateError);
    expect(attempts, 1);
  });
}
