part of '../client.dart';

/// Private conversations, system messages, replies, and mentions.
class MessageService extends _ApiService {
  /// Creates the messaging API for [client]. See [OttohubClient.messages].
  MessageService(super.client);

  /// Default page size for the conversation list endpoint.
  static const conversationPageSize = 12;

  /// OTTOhub delivers system notices in the reserved conversation with UID 0.
  static const systemUserId = '0';

  /// Lists conversations in descending time order using [conversationPageSize] by
  /// default.
  Future<ApiResponse<ApiPage<User>>> conversations({
    int offset = 0,
    int limit = conversationPageSize,
  }) => page(
    method: 'GET',
    path: '/api/im/conversations',
    listKey: 'user_list',
    alternateListKey: 'friend_list',
    model: User.new,
    query: tokenQuery({'offset': offset, 'num': limit, 'if_time_desc': 1}),
  );

  /// Lists messages from the conversation with [userId] in descending time order.
  Future<ApiResponse<ApiPage<ApiObject>>> conversationMessages(
    String userId, {
    int offset = 0,
    int limit = 20,
  }) => page(
    method: 'GET',
    path: '/api/im/conversations/${Uri.encodeComponent(userId)}/messages',
    listKey: 'message_list',
    alternateListKey: 'messages',
    model: ApiObject.new,
    query: tokenQuery({'offset': offset, 'num': limit, 'if_time_desc': 1}),
  );

  /// Sends a private [message] to a positive user ID in [receiver].
  ///
  /// Blank messages are rejected. Line breaks are sent as literal `\n`
  /// sequences in the message text.
  Future<ApiResponse<ApiObject>> sendMessage({
    required int receiver,
    required String message,
  }) {
    if (receiver <= 0) {
      throw ArgumentError.value(
        receiver,
        'receiver',
        'Expected a positive UID',
      );
    }
    if (message.trim().isEmpty) {
      throw ArgumentError('Message must not be empty');
    }
    return object(
      method: 'POST',
      path: '/api/im/messages',
      model: ApiObject.new,
      body: tokenBody({
        'receiver': receiver,
        'message': message.replaceAll(RegExp(r'\r\n?|\n'), r'\n'),
      }),
    );
  }

  /// Low-level PATCH retained for compatibility. The website does not use
  /// this as a read receipt.
  Future<ApiResponse<ApiObject>> updateConversation(JsonObject fields) =>
      object(
        method: 'PATCH',
        path: '/api/im/conversations',
        model: ApiObject.new,
        body: tokenBody(fields),
      );

  /// Low-level PATCH retained for compatibility. No read-receipt request
  /// body was observed for this route.
  Future<ApiResponse<ApiObject>> updateConversationMessages(
    String userId,
    JsonObject fields,
  ) => object(
    method: 'PATCH',
    path: '/api/im/conversations/${Uri.encodeComponent(userId)}/messages',
    model: ApiObject.new,
    body: tokenBody(fields),
  );

  /// Reads the current account's unread private-message count.
  Future<ApiResponse<ApiObject>> unreadCount() => object(
    method: 'GET',
    path: '/api/im/unread-count',
    model: ApiObject.new,
    query: tokenQuery(null),
  );

  /// Lists notices in the reserved system conversation using a GET request.
  Future<ApiResponse<ApiPage<ApiObject>>> systemMessages({
    int offset = 0,
    int limit = 20,
  }) => conversationMessages(systemUserId, offset: offset, limit: limit);

  /// Recalls an outgoing message by its positive, server-assigned `msg_id`.
  Future<ApiResponse<ApiObject>> recallMessage(int messageId) {
    if (messageId <= 0) {
      throw ArgumentError.value(
        messageId,
        'messageId',
        'Expected a positive msg_id',
      );
    }
    return _deleteMessage(messageId.toString());
  }

  /// Deletes the system notice identified by its message [id].
  Future<ApiResponse<ApiObject>> deleteSystemMessage(String id) =>
      _deleteMessage(id);

  Future<ApiResponse<ApiObject>> _deleteMessage(String id) => object(
    method: 'DELETE',
    path: '/api/im/messages/${Uri.encodeComponent(id)}',
    model: ApiObject.new,
    body: tokenBody(),
  );

  /// Lists comment-reply notifications for the current account.
  Future<ApiResponse<ApiPage<CommentReplyNotification>>> commentReplies({
    int offset = 0,
    int limit = 20,
    int? kind,
    int? contentType,
    bool? isRead,
  }) => page(
    method: 'GET',
    path: '/api/im/comment-replies',
    listKey: 'list',
    totalKey: 'total',
    model: CommentReplyNotification.new,
    query: tokenQuery({
      'offset': offset,
      'num': limit,
      'kind': ?kind,
      'content_type': ?contentType,
      if (isRead != null) 'is_read': isRead ? 1 : 0,
    }),
  );

  /// Reads the current account's unread comment-reply count.
  Future<ApiResponse<ApiObject>> commentRepliesUnreadCount() =>
      _notificationUnread('comment-replies');

  /// Marks the comment-reply notification with [id] as read.
  Future<ApiResponse<ApiObject>> markCommentReplyRead(String id) =>
      _markNotificationRead('comment-replies', id);

  /// Marks all comment-reply notifications for the current account as read.
  Future<ApiResponse<ApiObject>> markAllCommentRepliesRead() =>
      _markAllNotificationsRead('comment-replies');

  /// Lists @mention notifications for the current account.
  Future<ApiResponse<ApiPage<MentionNotification>>> mentions({
    int offset = 0,
    int limit = 20,
    int? contextType,
    int? contentType,
    bool? isRead,
  }) => page(
    method: 'GET',
    path: '/api/im/mentions',
    listKey: 'list',
    totalKey: 'total',
    model: MentionNotification.new,
    query: tokenQuery({
      'offset': offset,
      'num': limit,
      'context_type': ?contextType,
      'content_type': ?contentType,
      if (isRead != null) 'is_read': isRead ? 1 : 0,
    }),
  );

  /// Reads the current account's unread mention count.
  Future<ApiResponse<ApiObject>> mentionsUnreadCount() =>
      _notificationUnread('mentions');

  /// Marks the mention notification with [id] as read.
  Future<ApiResponse<ApiObject>> markMentionRead(String id) =>
      _markNotificationRead('mentions', id);

  /// Marks all mention notifications for the current account as read.
  Future<ApiResponse<ApiObject>> markAllMentionsRead() =>
      _markAllNotificationsRead('mentions');

  Future<ApiResponse<ApiObject>> _notificationUnread(String kind) => object(
    method: 'GET',
    path: '/api/im/$kind/unread-count',
    model: ApiObject.new,
    query: tokenQuery(null),
  );

  Future<ApiResponse<ApiObject>> _markNotificationRead(
    String kind,
    String id,
  ) => object(
    method: 'PATCH',
    path: '/api/im/$kind/${Uri.encodeComponent(id)}/read',
    model: ApiObject.new,
    body: tokenBody(),
  );

  Future<ApiResponse<ApiObject>> _markAllNotificationsRead(String kind) =>
      object(
        method: 'PATCH',
        path: '/api/im/$kind/read-all',
        model: ApiObject.new,
        body: tokenBody(),
      );
}
