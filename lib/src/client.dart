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
///
/// Each client keeps its own main-site, chat, and live-platform credentials in
/// memory. Use a separate client for each concurrent account session. Close
/// its WebSocket connections and call [close] when the session ends.
class OttohubClient {
  /// Creates a client with explicit timeout and retry settings in [options].
  ///
  /// Provide [token], [chatToken], or [liveToken] to use stored credentials.
  /// Use [AuthService.restoreSession] or [OtooLiveService.restoreSession] to
  /// validate the corresponding token and fetch the account profile or state.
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

  /// Private conversations, system notices, and inbox notifications.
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

  String? _token;
  int _tokenGeneration = 0;

  /// The main-site token held in memory, or `null` for an anonymous session.
  String? get token => _token;

  void _invalidateResponseCache() => _engine.invalidateCache();

  /// Changes the main-site token and clears the chat token and response cache.
  ///
  /// Assign `null` to clear the local main-site session. Assigning the current
  /// value has no effect.
  set token(String? value) {
    if (_token == value) return;
    _token = value;
    _tokenGeneration++;
    _chatToken = null;
    _invalidateResponseCache();
  }

  String? _chatToken;

  /// The OTTOchat token held in memory, or `null` if no token is available.
  ///
  /// Use [ChatService.exchangeToken] to obtain a token from a main-site session.
  String? get chatToken => _chatToken;

  /// Changes the OTTOchat token and clears the response cache.
  ///
  /// Assign `null` to clear the local chat session. Assigning the current value
  /// has no effect.
  set chatToken(String? value) {
    if (_chatToken == value) return;
    _chatToken = value;
    _invalidateResponseCache();
  }

  String? _liveToken;
  int _liveTokenGeneration = 0;

  /// The independent `otoo.live` token held in memory, if available.
  String? get liveToken => _liveToken;

  /// Changes the `otoo.live` token and clears the response cache.
  ///
  /// Assign `null` to clear the local live session. Assigning the current value
  /// has no effect.
  set liveToken(String? value) {
    if (_liveToken == value) return;
    _liveToken = value;
    _liveTokenGeneration++;
    _invalidateResponseCache();
  }

  /// Closes the configured HTTP transport and releases its owned resources.
  ///
  /// The default transport is owned by the SDK and is closed here. A supplied
  /// [http.Client] remains caller-owned. A supplied `OttohubHttpTransport` is
  /// closed here, so its resources should be dedicated to this client.
  /// Close active [OttohubChatConnection] instances separately.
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

  /// Runs [operation] with a default cancellation token for SDK HTTP requests.
  ///
  /// Requests in the scope use [cancellationToken] unless the method receives
  /// an explicit token. Cancelling the token ends pending SDK requests with
  /// [OttohubCancelledException]. Close chat WebSockets independently.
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
enum ApiHost {
  /// Main site, configured by [OttohubOptions.apiBaseUri].
  main,

  /// OTTOchat, configured by [OttohubOptions.chatBaseUri].
  chat,

  /// Download center, configured by [OttohubOptions.downloadBaseUri].
  download,

  /// Independent `otoo.live` platform, configured by [OttohubOptions.liveBaseUri].
  live,
}

/// Generic request API for uncovered or newly added routes.
class RawApi {
  /// Wraps the given client for low-level requests. See [OttohubClient.raw].
  RawApi(this._client);

  final OttohubClient _client;

  /// Sends an API request and returns its decoded response envelope.
  ///
  /// [path] is resolved from the root of [host]. Non-null [query] values are
  /// converted to strings and merged with any query parameters in [path].
  /// [body] uses JSON encoding by default. Set [formEncoded] to encode a map
  /// as form data.
  ///
  /// Supply endpoint credentials explicitly through [headers], [query], or
  /// [body]. An explicit [cancellationToken] overrides the client's scope.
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
  /// Wraps an existing channel. Use [ChatService.connect] to open a room.
  OttohubChatConnection(this._channel);

  final WebSocketChannel _channel;

  /// Incoming WebSocket frames as delivered by the channel.
  ///
  /// Decode text frames as JSON when the chat protocol calls for it.
  Stream<Object?> get stream => _channel.stream;

  /// Sends a JSON-encoded chat frame.
  void send(JsonObject message) => _channel.sink.add(jsonEncode(message));

  /// Closes the channel with optional WebSocket close [code] and [reason].
  Future<void> close([int? code, String? reason]) =>
      _channel.sink.close(code, reason);
}
