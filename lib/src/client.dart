import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:web_socket_channel/web_socket_channel.dart';

import 'config.dart';
import 'cancellation.dart';
import 'exceptions.dart';
import 'http_engine.dart';
import 'markdown_text.dart';
import 'models.dart';
import 'pagination.dart';

part 'services/service_base.dart';
part 'services/auth_service.dart';
part 'services/video_service.dart';
part 'services/blog_service.dart';
part 'services/channel_service.dart';
part 'services/following_service.dart';
part 'services/comment_service.dart';
part 'services/seiga_service.dart';
part 'services/media_service.dart';
part 'services/upload_service.dart';
part 'services/moderation_service.dart';
part 'services/message_service.dart';
part 'services/chat_service.dart';
part 'services/system_service.dart';
part 'services/collection_service.dart';
part 'services/live_service.dart';

const _cancellationZoneKey = Object();

/// Cross-platform client for OTTOhub REST and chat APIs.
class OttohubClient {
  /// Creates a client. [options] requires explicit timeout and retry policy.
  OttohubClient({
    required this.options,
    String? token,
    String? chatToken,
    String? liveToken,
  }) : _engine = HttpEngine(options) {
    _token = token;
    _chatToken = chatToken;
    _liveToken = liveToken;
    raw = RawApi(this);
    auth = AuthService(this);
    videos = VideoService(this);
    blogs = BlogService(this);
    posts = PostService(this);
    channels = ChannelService(this);
    following = FollowingService(this);
    comments = CommentService(this);
    seiga = SeigaService(this);
    media = MediaService(this);
    uploads = UploadService(this);
    moderation = ModerationService(this);
    messages = MessageService(this);
    chat = ChatService(this);
    system = SystemService(this);
    collections = CollectionService(this);
  }

  /// Client configuration.
  final OttohubOptions options;

  final HttpEngine _engine;
  bool _closed = false;

  /// Low-level raw API access for routes without a typed convenience method.
  late final RawApi raw;

  /// Account and profile APIs.
  late final AuthService auth;

  /// Video APIs.
  late final VideoService videos;

  /// Blog APIs.
  late final BlogService blogs;

  /// Mobile post-list APIs confirmed in the official Android client.
  late final PostService posts;

  /// Channel APIs.
  late final ChannelService channels;

  /// User following and block APIs.
  late final FollowingService following;

  /// Comment and danmaku APIs.
  late final CommentService comments;

  /// Static-image APIs.
  late final SeigaService seiga;

  /// Media library APIs.
  late final MediaService media;

  /// Presigned upload workflows.
  late final UploadService uploads;

  /// Moderation and reporting APIs.
  late final ModerationService moderation;

  /// System messages and notifications.
  late final MessageService messages;

  /// Chat REST and WebSocket APIs.
  late final ChatService chat;

  /// Public system and slideshow APIs.
  late final SystemService system;

  /// User collections for videos and blogs.
  late final CollectionService collections;

  /// APIs for the OTTOhub-recognized third-party live platform at `otoo.live`.
  late final OtooLiveService otooLive = OtooLiveService(this);

  /// Compatibility alias for [otooLive].
  OtooLiveService get live => otooLive;

  /// Main-site token held in memory only.
  String? _token;
  int _tokenGeneration = 0;

  String? get token => _token;

  void _invalidateResponseCache() => _engine.invalidateCache();

  set token(String? value) {
    if (_token == value) return;
    _token = value;
    _tokenGeneration++;
    _chatToken = null;
    _invalidateResponseCache();
  }

  /// Chat token held in memory only.
  String? _chatToken;

  String? get chatToken => _chatToken;

  set chatToken(String? value) {
    if (_chatToken == value) return;
    _chatToken = value;
    _invalidateResponseCache();
  }

  /// Independent third-party live-platform token held in memory only.
  String? _liveToken;
  int _liveTokenGeneration = 0;

  String? get liveToken => _liveToken;

  set liveToken(String? value) {
    if (_liveToken == value) return;
    _liveToken = value;
    _liveTokenGeneration++;
    _invalidateResponseCache();
  }

  /// Closes the configured HTTP transport and releases its owned resources.
  ///
  /// The default transport is owned by the SDK and is closed here. A supplied
  /// [http.Client] remains caller-owned. A supplied [OttohubHttpTransport] is
  /// closed here, so its resources should be dedicated to this client.
  void close() {
    if (_closed) return;
    _closed = true;
    options.httpTransport.close();
  }

  Future<ApiResponse<T>> _request<T>({
    required String method,
    required String path,
    required JsonDecoder<T> decode,
    ApiHost host = ApiHost.main,
    Map<String, Object?>? query,
    Map<String, String> headers = const {},
    Object? body,
    bool formEncoded = false,
    OttohubCancellationToken? cancellationToken,
  }) {
    if (_closed) throw StateError('OttohubClient is closed.');
    final activeCancellationToken =
        cancellationToken ??
        Zone.current[_cancellationZoneKey] as OttohubCancellationToken?;
    final base = switch (host) {
      ApiHost.main => options.apiBaseUri,
      ApiHost.chat => options.chatBaseUri,
      ApiHost.download => options.downloadBaseUri,
      ApiHost.live => options.liveBaseUri,
    };
    final uri = _buildUri(base, path, query);
    return _engine.request<T>(
      uri: uri,
      method: method,
      decode: decode,
      headers: headers,
      body: body,
      formEncoded: formEncoded,
      cancellationToken: activeCancellationToken,
    );
  }

  /// Runs typed service calls inside a cancellation scope.
  ///
  /// Every SDK HTTP request started by [operation] uses [cancellationToken],
  /// including methods that do not expose a token parameter directly.
  Future<T> withCancellationToken<T>(
    OttohubCancellationToken cancellationToken,
    Future<T> Function() operation,
  ) => runZoned(
    operation,
    zoneValues: {_cancellationZoneKey: cancellationToken},
  );

  Uri _buildUri(Uri base, String path, Map<String, Object?>? query) {
    final normalized = path.startsWith('/') ? path : '/$path';
    final endpoint = base.resolve(normalized);
    if (query == null || query.isEmpty) return endpoint;
    final values = <String, String>{...endpoint.queryParameters};
    for (final entry in query.entries) {
      final value = entry.value;
      if (value != null) values[entry.key] = value.toString();
    }
    return endpoint.replace(queryParameters: values);
  }

  Future<http.Response> _upload({
    required Uri uri,
    required Stream<List<int>> bytes,
    required int contentLength,
    required String contentType,
    Map<String, String> headers = const {},
    OttohubCancellationToken? cancellationToken,
  }) {
    if (_closed) throw StateError('OttohubClient is closed.');
    final activeCancellationToken =
        cancellationToken ??
        Zone.current[_cancellationZoneKey] as OttohubCancellationToken?;
    return _engine.upload(
      uri: uri,
      bytes: bytes,
      contentLength: contentLength,
      contentType: contentType,
      headers: headers,
      cancellationToken: activeCancellationToken,
    );
  }
}

/// Identifies one of the OTTOhub HTTP API services.
enum ApiHost { main, chat, download, live }

/// Generic request API for uncovered or newly added routes.
class RawApi {
  RawApi(this._client);

  final OttohubClient _client;

  /// Sends an API request and returns its decoded response envelope.
  Future<ApiResponse<Object?>> request({
    required String method,
    required String path,
    ApiHost host = ApiHost.main,
    Map<String, Object?>? query,
    Map<String, String> headers = const {},
    Object? body,
    bool formEncoded = false,
    OttohubCancellationToken? cancellationToken,
  }) => _client._request<Object?>(
    method: method,
    path: path,
    host: host,
    query: query,
    headers: headers,
    body: body,
    formEncoded: formEncoded,
    cancellationToken: cancellationToken,
    decode: (value) => value,
  );
}

/// WebSocket message stream for OTTOchat.
class OttohubChatConnection {
  OttohubChatConnection(this._channel);

  final WebSocketChannel _channel;

  /// Incoming frames.
  Stream<Object?> get stream => _channel.stream;

  /// Sends a JSON-encoded chat frame.
  void send(JsonObject message) => _channel.sink.add(jsonEncode(message));

  /// Closes the channel.
  Future<void> close([int? code, String? reason]) =>
      _channel.sink.close(code, reason);
}
