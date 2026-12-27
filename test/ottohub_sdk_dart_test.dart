import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:ottohub_sdk_dart/ottohub_sdk_dart.dart';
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

class _TrackedHttpClient extends http.BaseClient {
  bool isClosed = false;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async =>
      http.StreamedResponse(Stream<List<int>>.empty(), 200);

  @override
  void close() => isClosed = true;
}

String _weekday(int weekday) =>
    const ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'][weekday - 1];

String _month(int month) => const [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
][month - 1];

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

    test('does not close a caller-owned HTTP client', () {
      final httpClient = _TrackedHttpClient();
      final client = OttohubClient(options: optionsFor(httpClient));

      client.close();

      expect(httpClient.isClosed, isFalse);
      httpClient.close();
      expect(httpClient.isClosed, isTrue);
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
        response.data.items.single.markdownContent?.source,
        '**post body**',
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

    test(
      'offers an explicit password login method for the main site',
      () async {
        final httpClient = MockClient(
          (_) async => http.Response(
            jsonEncode({
              'status': 'success',
              'data': {'uid': 42, 'token': 'main-token'},
            }),
            200,
          ),
        );
        final client = OttohubClient(options: optionsFor(httpClient));

        final response = await client.auth.loginWithPassword(
          uidOrEmail: 'user@example.test',
          password: 'secret',
        );

        expect(response.data.token, 'main-token');
        expect(client.token, 'main-token');
        client.close();
      },
    );

    test(
      'supports the separate live-site login and Bearer auth flow',
      () async {
        final requests = <http.Request>[];
        final httpClient = MockClient((request) async {
          requests.add(request);
          if (request.url.path == '/api/auth/login') {
            expect(request.url.host, 'otoo.live');
            return http.Response(
              jsonEncode({
                'status': 'success',
                'session_token': 'live-token',
                'user': {'uid': 42, 'username': 'viewer'},
              }),
              200,
            );
          }
          if (request.url.path == '/api/auth/me') {
            return http.Response(
              jsonEncode({
                'status': 'success',
                'user': {'uid': 42},
                'room': {'uuid': 'room-1'},
                'live_state': {'online': false},
              }),
              200,
            );
          }
          if (request.url.path == '/api/live/list') {
            return http.Response(
              jsonEncode({
                'status': 'success',
                'list': [
                  {
                    'uuid': 'room-1',
                    'title': '**Test room**',
                    'owner_uid': 42,
                    'owner_name': 'viewer',
                    'online': true,
                    'viewers': 8,
                    'tags': ['test'],
                  },
                ],
              }),
              200,
            );
          }
          if (request.url.path == '/api/live/play-lines') {
            return http.Response(
              jsonEncode({
                'status': 'success',
                'lines': [
                  {'name': 'default', 'base': 'https://stream.example.test'},
                ],
              }),
              200,
            );
          }
          if (request.url.path == '/api/site/settings') {
            return http.Response(
              jsonEncode({
                'status': 'success',
                'settings': {'announcement': '**Welcome**'},
              }),
              200,
            );
          }
          return http.Response('not found', 404);
        });
        final client = OttohubClient(options: optionsFor(httpClient));

        final login = await client.otooLive.login(
          uidOrEmail: 'viewer@example.test',
          password: 'secret',
        );
        final account = await client.otooLive.currentAccount();
        final streams = await client.otooLive.listRooms();
        final lines = await client.otooLive.playLines();
        final settings = await client.otooLive.siteSettings();

        expect(login.data.token, 'live-token');
        expect(client.liveToken, 'live-token');
        expect(identical(client.live, client.otooLive), isTrue);
        expect(client.token, isNull);
        expect(requests[0].body, contains('"uid_email":"viewer@example.test"'));
        expect(requests[1].headers['Authorization'], 'Bearer live-token');
        expect(account.data.room?.string('uuid'), 'room-1');
        expect(streams.data.single.id, 'room-1');
        expect(streams.data.single.markdownTitle?.source, '**Test room**');
        expect(lines.data.single.baseUrl, 'https://stream.example.test');
        expect(settings.data.announcement?.source, '**Welcome**');
        client.close();
      },
    );

    test('restores a live-platform session using its saved token', () async {
      late String authorization;
      final httpClient = MockClient((request) async {
        authorization = request.headers['authorization']!;
        return http.Response(
          jsonEncode({
            'status': 'success',
            'user': {'uid': 42, 'username': 'viewer'},
            'room': null,
            'live_state': {'online': false},
          }),
          200,
        );
      });
      final client = OttohubClient(
        options: optionsFor(httpClient),
        liveToken: 'saved-live-token',
      );

      final account = await client.otooLive.restoreSession();

      expect(authorization, 'Bearer saved-live-token');
      expect(account.data.user?.string('username'), 'viewer');
      expect(client.liveToken, 'saved-live-token');
      client.close();
    });

    test('restores a main-site session from an injected token', () async {
      var statusCode = 200;
      late Uri requestedUri;
      final httpClient = MockClient((request) async {
        requestedUri = request.url;
        return http.Response(
          jsonEncode({
            'status': statusCode == 200 ? 'success' : 'error',
            if (statusCode == 200) 'data': {'uid': 42, 'username': 'reader'},
            if (statusCode != 200) 'message': 'denied',
          }),
          statusCode,
        );
      });
      final client = OttohubClient(
        options: optionsFor(httpClient),
        token: 'saved-main-token',
      );

      final profile = await client.auth.restoreSession();

      expect(requestedUri.path, '/api/profile');
      expect(requestedUri.queryParameters['token'], 'saved-main-token');
      expect(profile.data.username, 'reader');
      expect(client.token, 'saved-main-token');

      statusCode = 401;
      await expectLater(
        client.auth.restoreSession(),
        throwsA(isA<OttohubApiException>()),
      );
      expect(client.token, isNull);

      statusCode = 503;
      client.token = 'retry-main-token';
      await expectLater(
        client.auth.restoreSession(),
        throwsA(isA<OttohubApiException>()),
      );
      expect(client.token, 'retry-main-token');
      client.close();
    });

    test('a stale main-site 401 does not clear a replacement token', () async {
      final requestStarted = Completer<void>();
      final response = Completer<http.Response>();
      final httpClient = MockClient((_) async {
        requestStarted.complete();
        return response.future;
      });
      final client = OttohubClient(
        options: optionsFor(httpClient),
        token: 'old-token',
      );

      final restoring = client.auth.restoreSession();
      await requestStarted.future;
      client.token = 'new-token';
      response.complete(
        http.Response('{"status":"error","message":"denied"}', 401),
      );

      await expectLater(restoring, throwsA(isA<OttohubApiException>()));
      expect(client.token, 'new-token');
      client.close();
    });

    test('a stale main-site 401 does not clear a token restored after switching back', () async {
      final requestStarted = Completer<void>();
      final response = Completer<http.Response>();
      final httpClient = MockClient((_) async {
        requestStarted.complete();
        return response.future;
      });
      final client = OttohubClient(
        options: optionsFor(httpClient),
        token: 'same-token',
      );

      final restoring = client.auth.restoreSession();
      await requestStarted.future;
      client.token = 'other-token';
      client.token = 'same-token';
      response.complete(
        http.Response('{"status":"error","message":"denied"}', 401),
      );

      await expectLater(restoring, throwsA(isA<OttohubApiException>()));
      expect(client.token, 'same-token');
      client.close();
    });

    test(
      'a stale live-platform 401 does not clear a replacement token',
      () async {
        final requestStarted = Completer<void>();
        final response = Completer<http.Response>();
        final httpClient = MockClient((_) async {
          requestStarted.complete();
          return response.future;
        });
        final client = OttohubClient(
          options: optionsFor(httpClient),
          liveToken: 'old-token',
        );

        final restoring = client.otooLive.restoreSession();
        await requestStarted.future;
        client.liveToken = 'new-token';
        response.complete(
          http.Response('{"status":"error","message":"denied"}', 401),
        );

        await expectLater(restoring, throwsA(isA<OttohubApiException>()));
        expect(client.liveToken, 'new-token');
        client.close();
      },
    );

    test(
      'clears a rejected live-platform token but preserves it on server errors',
      () async {
        var statusCode = 401;
        final httpClient = MockClient((_) async {
          return http.Response(
            jsonEncode({'status': 'error', 'message': 'denied'}),
            statusCode,
          );
        });
        final client = OttohubClient(
          options: optionsFor(httpClient),
          liveToken: 'saved-live-token',
        );

        await expectLater(
          client.otooLive.resumeSession(client.liveToken!),
          throwsA(isA<OttohubApiException>()),
        );
        expect(client.liveToken, isNull);

        statusCode = 503;
        client.liveToken = 'retry-live-token';
        await expectLater(
          client.otooLive.resumeSession(client.liveToken!),
          throwsA(isA<OttohubApiException>()),
        );
        expect(client.liveToken, 'retry-live-token');
        client.close();
      },
    );

    test(
      'clears derived chat credentials and cached data when switching accounts',
      () async {
        var requests = 0;
        final client = OttohubClient(
          options: OttohubOptions(
            requestTimeout: const Duration(seconds: 2),
            retryPolicy: const RetryPolicy.none(),
            httpClient: MockClient((_) async {
              requests++;
              return http.Response(
                jsonEncode({
                  'status': 'success',
                  'data': {'count': requests},
                }),
                200,
              );
            }),
            responseCache: MemoryOttohubResponseCache(
              maxAge: const Duration(minutes: 1),
              maxEntries: 10,
              maxBytes: 1024,
            ),
          ),
          token: 'account-one',
          chatToken: 'account-one-chat-token',
        );

        await client.raw.request(method: 'GET', path: '/account-data');
        await client.raw.request(method: 'GET', path: '/account-data');
        expect(requests, 1);

        client.token = 'account-two';
        expect(client.chatToken, isNull);
        expect(client.token, 'account-two');
        await client.raw.request(method: 'GET', path: '/account-data');

        expect(requests, 2);
        client.close();
      },
    );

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
              'collection_list': ['Favorites'],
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
        expect(response.data.items.single, 'Favorites');
        expect(response.raw['collection_list'], isA<List>());
        client.close();
      },
    );

    test(
      'parses observed conversation and notification response keys',
      () async {
        final httpClient = MockClient((request) async {
          if (request.url.path.endsWith('/api/im/conversations')) {
            return http.Response(
              jsonEncode({
                'status': 'success',
                'data': {
                  'user_list': [
                    {
                      'uid': 42,
                      'username': 'otto',
                      'last_message': '**hello**',
                      'new_message_num': 2,
                    },
                  ],
                },
              }),
              200,
            );
          }
          return http.Response(
            jsonEncode({
              'status': 'success',
              'data': {
                'list': [
                  {
                    'rid': 7,
                    'sender_uid': 42,
                    'sender_username': 'otto',
                    'is_read': 0,
                    'content': '**reply**',
                  },
                ],
                'total': 9,
              },
            }),
            200,
          );
        });
        final client = OttohubClient(
          options: optionsFor(httpClient),
          token: 'token',
        );

        final conversations = await client.messages.conversations();
        final replies = await client.messages.commentReplies();

        expect(conversations.data.items.single.newMessageCount, 2);
        expect(conversations.data.items.single.lastMessage, '**hello**');
        expect(replies.data.totalCount, 9);
        expect(replies.data.items.single.id, '7');
        expect(replies.data.items.single.markdownBody?.source, '**reply**');
        client.close();
      },
    );

    test(
      'auto-reply preserves disabled text and sends numeric flags',
      () async {
        final requests = <http.Request>[];
        final client = OttohubClient(
          token: 'test',
          options: optionsFor(
            MockClient((request) async {
              requests.add(request);
              expect(request.url.path, '/api/following/auto_reply');
              final enabled = request.method == 'PUT'
                  ? jsonDecode(request.body)['enabled']
                  : 0;
              return http.Response(
                jsonEncode({
                  'status': 'success',
                  'data': {
                    'configured': request.method != 'DELETE',
                    'enabled': enabled,
                    'message': 'hello',
                  },
                }),
                200,
              );
            }),
          ),
        );
        addTearDown(client.close);
        final following = client.following;
        final current = (await following.getAutoReply()).data;
        expect(
          (current.configured, current.enabled, current.message),
          (true, false, 'hello'),
        );
        expect(requests.single.url.queryParameters, {'token': 'test'});
        for (final enabled in [true, false]) {
          final saved = await following.setAutoReply(
            enabled: enabled,
            message: 'hello',
          );
          expect(saved.data.enabled, enabled);
          expect(jsonDecode(requests.last.body), {
            'token': 'test',
            'enabled': enabled ? 1 : 0,
            'message': 'hello',
          });
        }
        expect((await following.deleteAutoReply()).data.configured, isFalse);
        expect(jsonDecode(requests.last.body), {'token': 'test'});
        for (final text in ['   ', '🎬' * 112]) {
          expect(
            () => following.setAutoReply(enabled: true, message: text),
            throwsArgumentError,
          );
        }
        expect(requests.map((r) => r.method), ['GET', 'PUT', 'PUT', 'DELETE']);
      },
    );

    test('notification filters preserve zero and omit unset fields', () async {
      final queries = <Map<String, String>>[];
      final client = OttohubClient(
        token: 'test',
        options: optionsFor(
          MockClient((request) async {
            expect(request.method, 'GET');
            queries.add(request.url.queryParameters);
            return http.Response('{"data":{"list":[],"total":0}}', 200);
          }),
        ),
      );
      addTearDown(client.close);
      await client.messages.commentReplies(
        kind: 0,
        contentType: 1,
        isRead: false,
      );
      await client.messages.mentions(
        contextType: 2,
        contentType: 1,
        isRead: true,
      );
      await client.messages.mentions();
      const defaults = {'token': 'test', 'offset': '0', 'num': '20'};
      expect(queries, [
        {...defaults, 'kind': '0', 'content_type': '1', 'is_read': '0'},
        {...defaults, 'context_type': '2', 'content_type': '1', 'is_read': '1'},
        defaults,
      ]);
    });

    test(
      'staff invitations distinguish invitation, owner and video IDs',
      () async {
        final client = OttohubClient(
          options: optionsFor(
            MockClient((request) async {
              expect(request.url.path, '/api/video/staff/invites');
              return http.Response(
                '{"data":{"invite_list":[{"id":4,"vid":"12","owner_uid":3,"owner_username":"A","invited_at":"2026-12-27"}],"total_count":5}}',
                200,
              );
            }),
          ),
        );
        addTearDown(client.close);
        final page = (await client.videos.staffInvites()).data;
        final item = page.items.single;
        expect(
          (item.id, item.videoId, item.ownerId, item.ownerName, item.invitedAt),
          ('4', '12', '3', 'A', '2026-12-27'),
        );
        expect(page.totalCount, 5);
      },
    );

    test(
      'parses observed chat history and multipart presigned responses',
      () async {
        final httpClient = MockClient((request) async {
          if (request.url.path.endsWith('/api/rooms/main/messages')) {
            return http.Response(
              jsonEncode({
                'status': 'success',
                'data': {
                  'room': 'main',
                  'message_list': [
                    {
                      'id': 8,
                      'room': 'main',
                      'uid': 42,
                      'username': 'otto',
                      'content': '**hello**',
                      'created_at': '2026-12-15 12:00:00',
                      'reply': null,
                    },
                  ],
                  'pinned_announcement': {
                    'room': 'main',
                    'content': 'Welcome',
                    'pinned': true,
                    'updated_by': 1,
                  },
                },
              }),
              200,
            );
          }
          return http.Response(
            jsonEncode({
              'status': 'success',
              'data': {
                'upload_id': 'upload-id',
                'file_name': 'video.mp4',
                'path': 'videos/video.mp4',
                'video_index': 1,
                'max_file_size': 1000,
                'part_count': 2,
                'min_part_size': 5,
                'parts': [
                  {'part_number': 1, 'url': 'https://storage.test/one'},
                  {'part_number': 2, 'url': 'https://storage.test/two'},
                ],
              },
            }),
            200,
          );
        });
        final client = OttohubClient(
          options: optionsFor(httpClient),
          chatToken: 'chat-token',
        );

        final history = await client.chat.roomHistory('main');
        final page = await client.chat.roomMessages('main');
        final upload = await client.uploads.requestMultipartVideoUpload(
          extension: 'mp4',
          partCount: 2,
        );

        expect(history.data.messages.single.id, '8');
        expect(
          history.data.messages.single.markdownContent?.source,
          '**hello**',
        );
        expect(history.data.pinnedAnnouncement?.pinned, isTrue);
        expect(page.data.items.single.id, '8');
        expect(upload.data.parts.map((part) => part.partNumber), [1, 2]);
        expect(upload.data.minPartSize, 5);
        client.close();
      },
    );

    test('maps observed moderation log and collection-video models', () async {
      final httpClient = MockClient((request) async {
        if (request.url.path.endsWith('/api/moderation/logs')) {
          return http.Response(
            jsonEncode({
              'status': 'success',
              'data': {
                'logs': [
                  {
                    'log_id': 3,
                    'audit_type': 'video',
                    'action': 2,
                    'is_read': 0,
                    'target_id': null,
                    'target_detail': {'type': 'video', 'uid': 42},
                  },
                ],
                'role': 'owner',
                'is_audit': 0,
                'is_admin': 0,
                'offset': 0,
                'num': 1,
              },
            }),
            200,
          );
        }
        return http.Response(
          jsonEncode({
            'status': 'success',
            'video_list': [
              {
                'vid': 5,
                'uid': 42,
                'title': 'Video',
                'collection_sort_order': 1,
                'view_count': 10,
              },
            ],
          }),
          200,
        );
      });
      final client = OttohubClient(
        options: optionsFor(httpClient),
        token: 'token',
      );

      final logs = await client.moderation.logs(limit: 1);
      final videos = await client.collections.items(
        type: 'videos',
        userId: '42',
        collection: 'Favorites',
      );

      expect(logs.data.items.single.auditType, 'video');
      expect(logs.data.items.single.targetDetail?['uid'], 42);
      expect(videos.data.items.single, isA<CollectionVideo>());
      expect((videos.data.items.single as CollectionVideo).viewCount, 10);
      client.close();
    });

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

    test(
      'records sanitized request errors without masking the API error',
      () async {
        final events = <OttohubErrorEvent>[];
        var handlerCalls = 0;
        final httpClient = MockClient(
          (_) async => http.Response(
            jsonEncode({
              'status': 'error',
              'code': 'error_token',
              'message': 'The request was denied.',
            }),
            401,
          ),
        );
        final client = OttohubClient(
          options: OttohubOptions(
            requestTimeout: const Duration(seconds: 2),
            retryPolicy: const RetryPolicy.none(),
            httpClient: httpClient,
            errorLogger: events.add,
            errorHandler: (_) {
              handlerCalls++;
              throw StateError('handler failure');
            },
          ),
        );

        await expectLater(
          client.raw.request(
            method: 'GET',
            path: '/private',
            query: {'token': 'sensitive-value'},
          ),
          throwsA(isA<OttohubApiException>()),
        );

        expect(events, hasLength(1));
        expect(events.single.uri.queryParameters['token'], '[REDACTED]');
        expect(events.single.message, isNot(contains('sensitive-value')));
        expect(events.single.statusCode, 401);
        expect(events.single.apiCode, 'error_token');
        expect(handlerCalls, 1);
        client.close();
      },
    );

    test('redacts credentials embedded in a URI user info section', () {
      final uri = redactErrorUri(
        Uri.parse('https://user:password@api.example.test/path?session=secret'),
      );

      expect(uri.userInfo, 'REDACTED');
      expect(uri.queryParameters['session'], '[REDACTED]');
      expect(uri.toString(), isNot(contains('password')));
    });

    test(
      'does not expose transport exception URLs in SDK errors or logs',
      () async {
        final events = <OttohubErrorEvent>[];
        final httpClient = MockClient((_) async {
          throw http.ClientException(
            'Network error for https://api.example.test/path?token=secret',
          );
        });
        final client = OttohubClient(
          options: OttohubOptions(
            requestTimeout: const Duration(seconds: 2),
            retryPolicy: const RetryPolicy.none(),
            errorLogger: events.add,
            httpClient: httpClient,
          ),
        );

        await expectLater(
          client.raw.request(
            method: 'GET',
            path: '/path',
            query: {'token': 'secret'},
          ),
          throwsA(
            isA<OttohubTransportException>().having(
              (error) => error.message,
              'message',
              isNot(contains('secret')),
            ),
          ),
        );

        expect(events.single.message, isNot(contains('secret')));
        expect(events.single.stackTrace.toString(), isNot(contains('secret')));
        client.close();
      },
    );

    test(
      'caches GET responses and clears them before a write request',
      () async {
        var getRequests = 0;
        final httpClient = MockClient((request) async {
          if (request.method == 'GET') {
            getRequests++;
            return http.Response(
              jsonEncode({
                'status': 'success',
                'data': {'count': getRequests},
              }),
              200,
            );
          }
          return http.Response(
            jsonEncode({'status': 'success', 'data': {}}),
            200,
          );
        });
        final client = OttohubClient(
          options: OttohubOptions(
            requestTimeout: const Duration(seconds: 2),
            retryPolicy: const RetryPolicy.none(),
            httpClient: httpClient,
            responseCache: MemoryOttohubResponseCache(
              maxAge: const Duration(minutes: 1),
              maxEntries: 10,
              maxBytes: 1024,
            ),
          ),
        );

        final first = await client.raw.request(method: 'GET', path: '/cached');
        final second = await client.raw.request(method: 'GET', path: '/cached');
        expect(first.data, {'count': 1});
        expect(second.data, {'count': 1});
        expect(getRequests, 1);

        await client.raw.request(method: 'POST', path: '/mutation');
        final afterMutation = await client.raw.request(
          method: 'GET',
          path: '/cached',
        );

        expect(afterMutation.data, {'count': 2});
        expect(getRequests, 2);
        client.close();
      },
    );

    test(
      'does not cache credential-bearing or presigned GET responses',
      () async {
        var requests = 0;
        final httpClient = MockClient((_) async {
          requests++;
          return http.Response(
            jsonEncode({
              'status': 'success',
              'data': {'count': requests},
            }),
            200,
          );
        });
        final client = OttohubClient(
          options: OttohubOptions(
            requestTimeout: const Duration(seconds: 2),
            retryPolicy: const RetryPolicy.none(),
            httpClient: httpClient,
            responseCache: MemoryOttohubResponseCache(
              maxAge: const Duration(minutes: 1),
              maxEntries: 10,
              maxBytes: 1024,
            ),
          ),
        );

        for (var attempt = 0; attempt < 2; attempt++) {
          await client.raw.request(
            method: 'GET',
            path: '/presigned',
            query: {'token': 'credential'},
          );
        }

        expect(requests, 2);
        client.close();
      },
    );

    test(
      'invalidated in-flight GET responses cannot repopulate the cache',
      () async {
        final responseStarted = Completer<void>();
        final response = Completer<http.Response>();
        var requests = 0;
        final httpClient = MockClient((request) async {
          if (request.method == 'POST') {
            return http.Response('{"status":"success","data":{}}', 200);
          }
          requests++;
          if (requests == 1) {
            responseStarted.complete();
            return response.future;
          }
          return http.Response(
            jsonEncode({
              'status': 'success',
              'data': {'count': requests},
            }),
            200,
          );
        });
        final client = OttohubClient(
          options: OttohubOptions(
            requestTimeout: const Duration(seconds: 2),
            retryPolicy: const RetryPolicy.none(),
            httpClient: httpClient,
            responseCache: MemoryOttohubResponseCache(
              maxAge: const Duration(minutes: 1),
              maxEntries: 10,
              maxBytes: 1024,
            ),
          ),
        );

        final pendingGet = client.raw.request(method: 'GET', path: '/race');
        await responseStarted.future;
        await client.raw.request(method: 'POST', path: '/mutate');
        response.complete(
          http.Response('{"status":"success","data":{"count":1}}', 200),
        );
        await pendingGet;
        final afterMutation = await client.raw.request(
          method: 'GET',
          path: '/race',
        );

        expect(afterMutation.data, {'count': 2});
        expect(requests, 2);
        client.close();
      },
    );

    test('revalidates stale cached responses with ETag', () async {
      var requests = 0;
      final httpClient = MockClient((request) async {
        requests++;
        if (request.headers['if-none-match'] == '"version-1"') {
          return http.Response(
            '',
            304,
            headers: {'cache-control': 'max-age=60', 'etag': '"version-1"'},
          );
        }
        return http.Response(
          '{"status":"success","data":{"version":1}}',
          200,
          headers: {'cache-control': 'max-age=60', 'etag': '"version-1"'},
        );
      });
      final client = OttohubClient(
        options: OttohubOptions(
          requestTimeout: const Duration(seconds: 2),
          retryPolicy: const RetryPolicy.none(),
          httpClient: httpClient,
          responseCache: MemoryOttohubResponseCache(
            maxAge: const Duration(milliseconds: 20),
            maxEntries: 10,
            maxBytes: 1024,
          ),
        ),
      );

      final first = await client.raw.request(method: 'GET', path: '/etag');
      await Future<void>.delayed(const Duration(milliseconds: 30));
      final revalidated = await client.raw.request(
        method: 'GET',
        path: '/etag',
      );
      final freshAgain = await client.raw.request(method: 'GET', path: '/etag');

      expect(first.data, {'version': 1});
      expect(revalidated.data, {'version': 1});
      expect(freshAgain.data, {'version': 1});
      expect(requests, 2);
      client.close();
    });

    test('does not cache responses with Vary star', () async {
      var requests = 0;
      final httpClient = MockClient((_) async {
        requests++;
        return http.Response(
          jsonEncode({
            'status': 'success',
            'data': {'count': requests},
          }),
          200,
          headers: {'vary': '*'},
        );
      });
      final client = OttohubClient(
        options: OttohubOptions(
          requestTimeout: const Duration(seconds: 2),
          retryPolicy: const RetryPolicy.none(),
          httpClient: httpClient,
          responseCache: MemoryOttohubResponseCache(
            maxAge: const Duration(minutes: 1),
            maxEntries: 10,
            maxBytes: 1024,
          ),
        ),
      );

      await client.raw.request(method: 'GET', path: '/vary');
      await client.raw.request(method: 'GET', path: '/vary');

      expect(requests, 2);
      client.close();
    });

    test(
      'bounds streamed HTTP response bodies and cancels the stream',
      () async {
        final responseCancelled = Completer<void>();
        final responseBody = StreamController<List<int>>(
          onCancel: responseCancelled.complete,
        );
        final httpClient = MockClient.streaming((_, _) async {
          scheduleMicrotask(() {
            responseBody
              ..add([1, 2, 3])
              ..add([4, 5])
              ..close();
          });
          return http.StreamedResponse(responseBody.stream, 200);
        });
        final client = OttohubClient(
          options: OttohubOptions(
            requestTimeout: const Duration(seconds: 2),
            retryPolicy: const RetryPolicy.none(),
            maxResponseBytes: 4,
            httpClient: httpClient,
          ),
        );

        await expectLater(
          client.raw.request(method: 'GET', path: '/oversized'),
          throwsA(
            isA<OttohubResponseTooLargeException>().having(
              (error) => error.maxResponseBytes,
              'maxResponseBytes',
              4,
            ),
          ),
        );
        await responseCancelled.future;
        client.close();
      },
    );

    test('bounds streamed presigned-upload response bodies', () async {
      final httpClient = MockClient.streaming((_, requestBody) async {
        await requestBody.toBytes();
        return http.StreamedResponse(Stream.value([1, 2, 3, 4, 5]), 200);
      });
      final client = OttohubClient(
        options: OttohubOptions(
          requestTimeout: const Duration(seconds: 2),
          retryPolicy: const RetryPolicy.none(),
          maxResponseBytes: 4,
          httpClient: httpClient,
        ),
      );

      await expectLater(
        client.uploads.putPresignedBytes(
          uri: Uri.https('storage.example.test', '/signed-object'),
          bytes: [1],
          contentType: 'application/octet-stream',
        ),
        throwsA(isA<OttohubResponseTooLargeException>()),
      );
      client.close();
    });

    test('cancels a retry delay before sending another attempt', () async {
      var attempts = 0;
      final firstAttemptStarted = Completer<void>();
      final httpClient = MockClient((_) async {
        attempts++;
        if (!firstAttemptStarted.isCompleted) firstAttemptStarted.complete();
        return http.Response('busy', 503, headers: {'retry-after': '10'});
      });
      final client = OttohubClient(
        options: OttohubOptions(
          requestTimeout: const Duration(seconds: 12),
          retryPolicy: const RetryPolicy(
            maxAttempts: 2,
            retryableStatusCodes: {503},
          ),
          httpClient: httpClient,
        ),
      );
      final cancellationToken = OttohubCancellationToken();
      final request = client.raw.request(
        method: 'GET',
        path: '/retry',
        cancellationToken: cancellationToken,
      );
      await firstAttemptStarted.future;
      cancellationToken.cancel();

      await expectLater(request, throwsA(isA<OttohubCancelledException>()));
      expect(attempts, 1);
      client.close();
    });

    test('honors HTTP-date Retry-After values', () async {
      var attempts = 0;
      final now = DateTime.now().toUtc();
      final retryAt = DateTime.utc(
        now.year,
        now.month,
        now.day,
        now.hour,
        now.minute,
        now.second,
      ).add(const Duration(seconds: 2));
      final httpDate =
          '${_weekday(retryAt.weekday)}, ${retryAt.day.toString().padLeft(2, '0')} '
          '${_month(retryAt.month)} ${retryAt.year.toString().padLeft(4, '0')} '
          '${retryAt.hour.toString().padLeft(2, '0')}:'
          '${retryAt.minute.toString().padLeft(2, '0')}:'
          '${retryAt.second.toString().padLeft(2, '0')} GMT';
      final httpClient = MockClient((_) async {
        attempts++;
        if (attempts == 1) {
          return http.Response('busy', 503, headers: {'retry-after': httpDate});
        }
        return http.Response(
          jsonEncode({'status': 'success', 'data': {}}),
          200,
        );
      });
      final client = OttohubClient(
        options: OttohubOptions(
          requestTimeout: const Duration(seconds: 3),
          retryPolicy: const RetryPolicy(
            maxAttempts: 2,
            retryableStatusCodes: {503},
          ),
          httpClient: httpClient,
        ),
      );
      final stopwatch = Stopwatch()..start();

      await client.raw.request(method: 'GET', path: '/retry-after-date');

      expect(attempts, 2);
      expect(stopwatch.elapsed, greaterThan(const Duration(milliseconds: 700)));
      client.close();
    });

    test('retries a write only when an idempotency key is supplied', () async {
      var attempts = 0;
      final idempotencyHeaders = <String?>[];
      final httpClient = MockClient((request) async {
        attempts++;
        idempotencyHeaders.add(request.headers['idempotency-key']);
        if (attempts == 1) return http.Response('busy', 503);
        return http.Response(
          jsonEncode({'status': 'success', 'data': {}}),
          200,
        );
      });
      final client = OttohubClient(
        options: OttohubOptions(
          requestTimeout: const Duration(seconds: 2),
          retryPolicy: const RetryPolicy(
            maxAttempts: 2,
            retryableStatusCodes: {503},
            retryUnsafeRequests: true,
          ),
          idempotencyKeyProvider: ({required method, required uri}) => 'key-1',
          httpClient: httpClient,
        ),
      );

      await client.raw.request(method: 'POST', path: '/mutation');

      expect(attempts, 2);
      expect(idempotencyHeaders, ['key-1', 'key-1']);
      client.close();
    });

    test(
      'honors Retry-After within the total request timeout budget',
      () async {
        var attempts = 0;
        final httpClient = MockClient((_) async {
          attempts++;
          return http.Response('busy', 503, headers: {'retry-after': '10'});
        });
        final client = OttohubClient(
          options: OttohubOptions(
            requestTimeout: const Duration(milliseconds: 50),
            retryPolicy: const RetryPolicy(
              maxAttempts: 2,
              retryableStatusCodes: {503},
            ),
            httpClient: httpClient,
          ),
        );

        await expectLater(
          client.raw.request(method: 'GET', path: '/retry-after'),
          throwsA(isA<OttohubTimeoutException>()),
        );
        expect(attempts, 1);
        client.close();
      },
    );

    test('does not retry unexpected local transport errors', () async {
      var attempts = 0;
      final httpClient = MockClient((_) async {
        attempts++;
        throw StateError('invalid local request setup');
      });
      final client = OttohubClient(
        options: optionsFor(
          httpClient,
          retryPolicy: const RetryPolicy(
            maxAttempts: 3,
            retryUnsafeRequests: true,
          ),
        ),
      );

      await expectLater(
        client.raw.request(method: 'POST', path: '/write'),
        throwsA(isA<OttohubTransportException>()),
      );
      expect(attempts, 1);
      client.close();
    });

    test('times out and cancels a stalled upload byte stream', () async {
      var wasCancelled = false;
      final source = StreamController<List<int>>(
        onCancel: () => wasCancelled = true,
      );
      final httpClient = MockClient((_) async => http.Response('', 200));
      final client = OttohubClient(
        options: OttohubOptions(
          requestTimeout: const Duration(milliseconds: 50),
          retryPolicy: const RetryPolicy.none(),
          httpClient: httpClient,
        ),
      );

      await expectLater(
        client.uploads.putPresigned(
          uri: Uri.https('storage.example.test', '/signed-object'),
          bytes: source.stream,
          contentLength: 1,
          contentType: 'application/octet-stream',
        ),
        throwsA(isA<OttohubTimeoutException>()),
      );

      expect(wasCancelled, isTrue);
      client.close();
    });

    test('cancels an upload stream when its token is cancelled', () async {
      var wasCancelled = false;
      final sourceListened = Completer<void>();
      final source = StreamController<List<int>>(
        onListen: sourceListened.complete,
        onCancel: () => wasCancelled = true,
      );
      final httpClient = MockClient((_) async => http.Response('', 200));
      final client = OttohubClient(options: optionsFor(httpClient));
      final cancellationToken = OttohubCancellationToken();
      final upload = client.uploads.putPresigned(
        uri: Uri.https('storage.example.test', '/signed-object'),
        bytes: source.stream,
        contentLength: 1,
        contentType: 'application/octet-stream',
        cancellationToken: cancellationToken,
      );
      await sourceListened.future;
      cancellationToken.cancel();

      await expectLater(upload, throwsA(isA<OttohubCancelledException>()));
      expect(wasCancelled, isTrue);
      client.close();
    });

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
