import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:ottohub_dart_api/ottohub_dart_api.dart';
import 'package:test/test.dart';

OttohubOptions optionsFor(
  http.Client client, {
  RetryPolicy retryPolicy = const RetryPolicy.none(),
  JsonParsingMode jsonParsingMode = JsonParsingMode.lenient,
}) => OttohubOptions(
  requestTimeout: const Duration(seconds: 2),
  retryPolicy: retryPolicy,
  jsonParsingMode: jsonParsingMode,
  httpClient: client,
);

void main() {
  group('OttohubClient', () {
    test('encodes query parameters and maps a typed video page', () async {
      late Uri requestedUri;
      final httpClient = MockClient((request) async {
        requestedUri = request.url;
        return http.Response(
          jsonEncode({
            'status': 'success',
            'data': {
              'video_list': [
                {'vid': 'v 1', 'title': 'Example'},
              ],
              'total_count': '1',
            },
          }),
          200,
        );
      });
      final client = OttohubClient(options: optionsFor(httpClient));

      final response = await client.videos.listNew(limit: 4, type: 2);

      expect(requestedUri.path, '/api/video/new');
      expect(requestedUri.queryParameters, {
        'offset': '0',
        'num': '4',
        'type': '2',
      });
      expect(response.data.items.single.id, 'v 1');
      expect(response.data.totalCount, 1);
      client.close();
    });

    test('maps mobile posts to their own typed model', () async {
      final httpClient = MockClient(
        (_) async => http.Response(
          jsonEncode({
            'status': 'success',
            'data': {
              'post_list': [
                {
                  'bid': 'post-1',
                  'uid': 'user-1',
                  'title': 'Post title',
                  'content': '**post body**',
                  'like_count': 4,
                  'attached_vid': 'video-1',
                },
              ],
            },
          }),
          200,
        ),
      );
      final client = OttohubClient(options: optionsFor(httpClient));

      final response = await client.posts.latest();

      expect(response.data.items.single, isA<Post>());
      expect(response.data.items.single.id, 'post-1');
      expect(response.data.items.single.likeCount, 4);
      expect(
        response.data.items.single.markdownContent?.toHtml(),
        contains('<strong>post body</strong>'),
      );
      client.close();
    });

    test('sends JSON token body and stores login result token', () async {
      late String requestBody;
      final httpClient = MockClient((request) async {
        requestBody = request.body;
        return http.Response(
          jsonEncode({
            'status': 'success',
            'data': {'uid': '42', 'token': 'memory-token'},
          }),
          200,
        );
      });
      final client = OttohubClient(options: optionsFor(httpClient));

      final response = await client.auth.login(
        uidOrEmail: 'user@example.test',
        password: 'secret',
      );

      expect(jsonDecode(requestBody), {
        'uid_email': 'user@example.test',
        'pw': 'secret',
      });
      expect(response.data.userId, '42');
      expect(client.token, 'memory-token');
      client.close();
    });

    test('sends Markdown source unchanged in comment requests', () async {
      late Map<String, Object?> requestBody;
      final httpClient = MockClient((request) async {
        requestBody = jsonDecode(request.body) as Map<String, Object?>;
        return http.Response(
          jsonEncode({'status': 'success', 'data': {}}),
          200,
        );
      });
      final client = OttohubClient(options: optionsFor(httpClient), token: 't');

      await client.comments.addBlogComment(
        blogId: 'blog-1',
        parentCommentId: 0,
        content: const MarkdownText('**hello**'),
      );

      expect(requestBody['content'], '**hello**');
      client.close();
    });

    test('unwraps media detail returned in a one-item media_list', () async {
      final httpClient = MockClient(
        (_) async => http.Response(
          jsonEncode({
            'status': 'success',
            'data': {
              'media_list': [
                {'media_id': 'media-1', 'title': 'Archive', 'extension': 'zip'},
              ],
            },
          }),
          200,
        ),
      );
      final client = OttohubClient(options: optionsFor(httpClient));

      final response = await client.media.detail('media-1');

      expect(response.data.id, 'media-1');
      expect(response.data.title, 'Archive');
      client.close();
    });

    test('reads channel total from pagination metadata', () async {
      final httpClient = MockClient(
        (_) async => http.Response(
          jsonEncode({
            'status': 'success',
            'data': {
              'channels': [],
              'pagination': {'page': 1, 'limit': 5, 'total': 27},
            },
          }),
          200,
        ),
      );
      final client = OttohubClient(options: optionsFor(httpClient));

      final response = await client.channels.list(pageSize: 5);

      expect(response.data.totalCount, 27);
      expect(response.data.pagination?['limit'], 5);
      client.close();
    });

    test('channel pager requests one-based page numbers', () async {
      final requestedPages = <String>[];
      final httpClient = MockClient((request) async {
        requestedPages.add(request.url.queryParameters['page']!);
        return http.Response(
          jsonEncode({
            'status': 'success',
            'data': {
              'channels': [
                {'channel_id': requestedPages.length.toString()},
              ],
              'pagination': {'page': requestedPages.length, 'limit': 1},
            },
          }),
          200,
        );
      });
      final client = OttohubClient(options: optionsFor(httpClient));
      final pager = client.channels.listPager(pageSize: 1, keyword: 'dart');

      await pager.loadNextPage();
      await pager.loadNextPage();

      expect(requestedPages, ['1', '2']);
      expect(pager.items.map((channel) => channel.id), ['1', '2']);
      client.close();
    });

    test(
      'parses a confirmed collection list without a data envelope',
      () async {
        final httpClient = MockClient(
          (_) async => http.Response(
            jsonEncode({
              'status': 'success',
              'collection_list': [
                {'name': 'Favorites', 'item_count': '3'},
              ],
            }),
            200,
          ),
        );
        final client = OttohubClient(options: optionsFor(httpClient));

        final response = await client.collections.collections(
          type: 'videos',
          userId: '1',
        );

        expect(response.data.items, hasLength(1));
        expect(response.data.items.single['name'], 'Favorites');
        expect(response.raw['collection_list'], isA<List>());
        client.close();
      },
    );

    test('strict mode rejects a missing paged response list', () async {
      final httpClient = MockClient(
        (_) async => http.Response(
          jsonEncode({
            'status': 'success',
            'data': {'total_count': 2},
          }),
          200,
        ),
      );
      final client = OttohubClient(
        options: optionsFor(
          httpClient,
          jsonParsingMode: JsonParsingMode.strict,
        ),
      );

      await expectLater(
        client.videos.listNew(),
        throwsA(isA<OttohubFormatException>()),
      );
      client.close();
    });

    test('strict mode rejects a mismatched typed model field', () async {
      final httpClient = MockClient(
        (_) async => http.Response(
          jsonEncode({
            'status': 'success',
            'data': {
              'video_list': [
                {'vid': 'valid', 'title': 42},
              ],
            },
          }),
          200,
        ),
      );
      final client = OttohubClient(
        options: optionsFor(
          httpClient,
          jsonParsingMode: JsonParsingMode.strict,
        ),
      );

      await expectLater(
        client.videos.listNew(),
        throwsA(isA<OttohubFormatException>()),
      );
      client.close();
    });

    test('lenient mode converts mismatched scalar model fields', () async {
      final httpClient = MockClient(
        (_) async => http.Response(
          jsonEncode({
            'status': 'success',
            'data': {
              'video_list': [
                {'vid': 42, 'title': 7},
              ],
            },
          }),
          200,
        ),
      );
      final client = OttohubClient(options: optionsFor(httpClient));

      final response = await client.videos.listNew();

      expect(response.data.items.single.id, '42');
      expect(response.data.items.single.title, '7');
      client.close();
    });

    test('lenient mode ignores non-object paged response items', () async {
      final httpClient = MockClient(
        (_) async => http.Response(
          jsonEncode({
            'status': 'success',
            'data': {
              'video_list': [
                {'vid': 'valid', 'title': 'Video'},
                'unexpected',
              ],
            },
          }),
          200,
        ),
      );
      final client = OttohubClient(options: optionsFor(httpClient));

      final response = await client.videos.listNew();

      expect(response.data.items, hasLength(1));
      expect(response.data.items.single.id, 'valid');
      client.close();
    });

    test('converts API error responses into a typed exception', () async {
      final httpClient = MockClient(
        (_) async => http.Response(
          jsonEncode({
            'status': 'error',
            'code': 'error_token',
            'message': 'Denied',
          }),
          401,
        ),
      );
      final client = OttohubClient(options: optionsFor(httpClient));

      await expectLater(
        client.auth.getProfile(),
        throwsA(
          isA<OttohubApiException>()
              .having((error) => error.statusCode, 'statusCode', 401)
              .having((error) => error.apiCode, 'apiCode', 'error_token'),
        ),
      );
      client.close();
    });

    test(
      'applies the caller configured retry policy to GET requests',
      () async {
        var attempts = 0;
        final httpClient = MockClient((_) async {
          attempts++;
          if (attempts == 1) return http.Response('busy', 503);
          return http.Response(
            jsonEncode({
              'status': 'success',
              'data': {'video_list': []},
            }),
            200,
          );
        });
        final client = OttohubClient(
          options: optionsFor(
            httpClient,
            retryPolicy: const RetryPolicy(
              maxAttempts: 2,
              retryableStatusCodes: {503},
            ),
          ),
        );

        await client.videos.listNew();

        expect(attempts, 2);
        client.close();
      },
    );

    test(
      'does not retry write requests unless explicitly configured',
      () async {
        var attempts = 0;
        final httpClient = MockClient((_) async {
          attempts++;
          return http.Response(jsonEncode({'message': 'busy'}), 503);
        });
        final client = OttohubClient(
          options: optionsFor(
            httpClient,
            retryPolicy: const RetryPolicy(
              maxAttempts: 3,
              retryableStatusCodes: {503},
            ),
          ),
        );

        await expectLater(
          client.videos.like('video-id'),
          throwsA(isA<OttohubApiException>()),
        );
        expect(attempts, 1);
        client.close();
      },
    );

    test('uploads in-memory bytes to a presigned URL', () async {
      late List<int> uploadedBytes;
      late Uri uploadedUri;
      late String contentType;
      final httpClient = MockClient((request) async {
        uploadedUri = request.url;
        uploadedBytes = request.bodyBytes;
        contentType = request.headers['content-type']!;
        return http.Response('', 200);
      });
      final client = OttohubClient(options: optionsFor(httpClient));

      await client.uploads.putPresignedBytes(
        uri: Uri.https('storage.example.test', '/signed-object'),
        bytes: [1, 2, 3, 255],
        contentType: 'video/mp4',
      );

      expect(uploadedUri.host, 'storage.example.test');
      expect(uploadedBytes, [1, 2, 3, 255]);
      expect(contentType, 'video/mp4');
      client.close();
    });
  });

  group('generated JSON models', () {
    test('parses numeric identifiers and string encoded numeric fields', () {
      final seiga = Seiga({
        'sid': '42',
        'title': 'Image',
        'page_count': '3',
        'future_field': 'preserved',
      });

      expect(seiga.id, 42);
      expect(seiga.pageCount, 3);
      expect(seiga.toJson()['future_field'], 'preserved');
      expect(seiga.toJson()['sid'], 42);
    });

    test('serializes known fields while retaining unknown response fields', () {
      final video = Video({
        'vid': 123,
        'title': 'Example',
        'cover_url': 'https://example.test/cover.jpg',
        'server_extension': {'version': 2},
      });

      expect(video.id, '123');
      expect(video.toJson(), {
        'vid': '123',
        'title': 'Example',
        'cover_url': 'https://example.test/cover.jpg',
        'server_extension': {'version': 2},
      });
    });
  });
}
