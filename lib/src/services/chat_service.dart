part of '../client.dart';

/// OTTOchat REST APIs and WebSocket connection setup.
class ChatService extends _ApiService {
  ChatService(super.client);

  /// Loads room history together with room and pinned-announcement metadata.
  Future<ApiResponse<ChatRoomHistory>> roomHistory(
    String room, {
    int limit = 50,
    String? beforeId,
  }) => call(
    method: 'GET',
    path: '/api/rooms/${Uri.encodeComponent(room)}/messages',
    host: ApiHost.chat,
    query: {'limit': limit, 'before_id': beforeId},
    headers: _authHeaders,
    decode: (value) => ChatRoomHistory(
      asJsonObject(value),
      parsingMode: client.options.jsonParsingMode,
    ),
  );

  Future<ApiResponse<ApiObject>> exchangeToken({String? mainToken}) =>
      object(
        method: 'POST',
        path: '/api/auth/exchange',
        host: ApiHost.chat,
        model: ApiObject.new,
        body: {'main_token': mainToken ?? client.token},
      ).then((response) {
        final value = response.data.string('chat_token');
        if (value != null) client.chatToken = value;
        return response;
      });

  Future<ApiResponse<ApiObject>> me() => call(
    method: 'GET',
    path: '/api/auth/me',
    host: ApiHost.chat,
    decode: (value) => ApiObject(asJsonObject(value)),
    headers: _authHeaders,
  );

  Future<ApiResponse<ApiObject>> logout() =>
      call(
        method: 'POST',
        path: '/api/auth/logout',
        host: ApiHost.chat,
        decode: (value) => ApiObject(asJsonObject(value)),
        headers: _authHeaders,
      ).then((response) {
        client.chatToken = null;
        return response;
      });

  Future<ApiResponse<ApiPage<ChatMessage>>> roomMessages(
    String room, {
    int limit = 50,
    String? beforeId,
    OttohubCancellationToken? cancellationToken,
  }) => _chatPage(
    '/api/rooms/${Uri.encodeComponent(room)}/messages',
    query: {'limit': limit, 'before_id': beforeId},
    listKey: 'message_list',
    model: ChatMessage.new,
    cancellationToken: cancellationToken,
  );

  /// Creates a cursor pager for room history. The API sends the previous
  /// message id as [before_id], so [cursorFromPage] should return the oldest
  /// message id from each decoded page when the server does not return an
  /// explicit `next_cursor` field.
  ApiCursorPager<ChatMessage, String> roomMessagesPager(
    String room, {
    required String? Function(ApiPage<ChatMessage> page) cursorFromPage,
    int pageSize = 50,
    String? initialCursor,
    int preloadThreshold = 0,
    void Function()? onChanged,
    ApiItemKey<ChatMessage>? itemKey,
  }) {
    OttohubCancellationToken? activeRequest;
    return ApiCursorPager<ChatMessage, String>(
      pageSize: pageSize,
      initialCursor: initialCursor,
      preloadThreshold: preloadThreshold,
      onChanged: onChanged,
      cancelInFlight: () => activeRequest?.cancel(),
      itemKey: itemKey ?? (message) => message.id,
      loader: ({required cursor, required limit}) async {
        final cancellationToken = OttohubCancellationToken();
        activeRequest = cancellationToken;
        final page = await roomMessages(
          room,
          limit: limit,
          beforeId: cursor,
          cancellationToken: cancellationToken,
        );
        final data = page.data;
        final nextCursor = data.nextCursor?.toString() ?? cursorFromPage(data);
        return ApiCursorPage<ChatMessage, String>(
          items: data.items,
          hasMore: data.hasMore ?? nextCursor != null,
          nextCursor: nextCursor,
          totalCount: data.totalCount,
        );
      },
    );
  }

  Future<ApiResponse<ApiPage<User>>> matchUsernames({
    required String match,
    int limit = 10,
  }) => page(
    method: 'GET',
    path: '/api/user/username-match',
    host: ApiHost.chat,
    listKey: 'user_list',
    model: User.new,
    query: {'match': match, 'num': limit},
    headers: _authHeaders,
  );

  Future<ApiResponse<ApiPage<ChatBlock>>> blocks() =>
      _chatPage('/api/blocks', listKey: 'block_list', model: ChatBlock.new);

  Future<ApiResponse<ApiObject>> addBlock(String userId) =>
      _chatObject('POST', '/api/blocks', body: {'uid': userId});

  Future<ApiResponse<ApiObject>> removeBlock(String userId) =>
      _chatObject('DELETE', '/api/blocks/${Uri.encodeComponent(userId)}');

  Future<ApiResponse<ApiObject>> deleteMessage(String id) =>
      _chatObject('DELETE', '/api/messages/${Uri.encodeComponent(id)}');

  Future<ApiResponse<ApiObject>> adminDeleteMessage(String id) =>
      _chatObject('DELETE', '/api/admin/messages/${Uri.encodeComponent(id)}');

  Future<ApiResponse<ApiPage<ApiObject>>> sensitiveWords() => _chatPage(
    '/api/admin/sensitive-words',
    listKey: 'sensitive_words',
    model: ApiObject.new,
  );

  Future<ApiResponse<ApiObject>> addSensitiveWord(JsonObject fields) =>
      _chatObject('POST', '/api/admin/sensitive-words', body: fields);

  Future<ApiResponse<ApiObject>> deleteSensitiveWord(String id) => _chatObject(
    'DELETE',
    '/api/admin/sensitive-words/${Uri.encodeComponent(id)}',
  );

  Future<ApiResponse<ApiPage<ApiObject>>> mutes() =>
      _chatPage('/api/admin/mutes', listKey: 'mutes', model: ApiObject.new);

  Future<ApiResponse<ApiObject>> addMute(JsonObject fields) =>
      _chatObject('POST', '/api/admin/mutes', body: fields);

  Future<ApiResponse<ApiObject>> removeMute(String id) =>
      _chatObject('DELETE', '/api/admin/mutes/${Uri.encodeComponent(id)}');

  Future<ApiResponse<ApiObject>> setRoomAnnouncement(
    String room,
    JsonObject fields,
  ) => _chatObject(
    'PUT',
    '/api/admin/rooms/${Uri.encodeComponent(room)}/announcement',
    body: fields,
  );

  Future<ApiResponse<ApiObject>> clearRoomAnnouncement(String room) =>
      _chatObject(
        'DELETE',
        '/api/admin/rooms/${Uri.encodeComponent(room)}/announcement',
      );

  OttohubChatConnection connect(String room) {
    final token = client.chatToken;
    if (token == null || token.isEmpty) {
      throw StateError('Exchange or set a chat token before connecting.');
    }
    final base = client.options.chatBaseUri;
    final uri = base.replace(
      scheme: base.scheme == 'https' ? 'wss' : 'ws',
      path: '/ws',
      queryParameters: {'room': room, 'token': token},
    );
    return OttohubChatConnection(client.options.webSocketConnector(uri));
  }

  Map<String, String> get _authHeaders => {
    if (client.chatToken != null) 'Authorization': 'Bearer ${client.chatToken}',
  };

  Future<ApiResponse<ApiPage<T>>> _chatPage<T extends ApiObject>(
    String path, {
    Map<String, Object?>? query,
    required String listKey,
    required _ModelDecoder<T> model,
    OttohubCancellationToken? cancellationToken,
  }) => page(
    method: 'GET',
    path: path,
    host: ApiHost.chat,
    listKey: listKey,
    model: model,
    query: query,
    headers: _authHeaders,
    cancellationToken: cancellationToken,
  );

  Future<ApiResponse<ApiObject>> _chatObject(
    String method,
    String path, {
    Object? body,
  }) => call(
    method: method,
    path: path,
    host: ApiHost.chat,
    body: body,
    headers: _authHeaders,
    decode: (value) => ApiObject(asJsonObject(value)),
  );
}
