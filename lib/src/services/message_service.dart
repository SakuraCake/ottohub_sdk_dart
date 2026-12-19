part of '../client.dart';

/// Private conversations, system messages, replies, and mentions.
class MessageService extends _ApiService {
  MessageService(super.client);

  /// The deployed inbox uses 12 rows. The generic page size of 20 is rejected.
  static const conversationPageSize = 12;

  /// OTTOhub delivers system notices in the reserved conversation with UID 0.
  static const systemUserId = '0';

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

  /// Sends a private message to a user, not the system conversation.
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

  Future<ApiResponse<ApiObject>> updateConversation(JsonObject fields) =>
      object(
        method: 'PATCH',
        path: '/api/im/conversations',
        model: ApiObject.new,
        body: tokenBody(fields),
      );

  Future<ApiResponse<ApiObject>> updateConversationMessages(
    String userId,
    JsonObject fields,
  ) => object(
    method: 'PATCH',
    path: '/api/im/conversations/${Uri.encodeComponent(userId)}/messages',
    model: ApiObject.new,
    body: tokenBody(fields),
  );

  Future<ApiResponse<ApiObject>> unreadCount() => object(
    method: 'GET',
    path: '/api/im/unread-count',
    model: ApiObject.new,
    query: tokenQuery(null),
  );

  /// Reads notices without marking them as read. /api/im/messages is for POST.
  Future<ApiResponse<ApiPage<ApiObject>>> systemMessages({
    int offset = 0,
    int limit = 20,
  }) => conversationMessages(systemUserId, offset: offset, limit: limit);

  /// Recalls an outgoing private message using its server-assigned msg_id.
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

  Future<ApiResponse<ApiObject>> deleteSystemMessage(String id) =>
      _deleteMessage(id);

  Future<ApiResponse<ApiObject>> _deleteMessage(String id) => object(
    method: 'DELETE',
    path: '/api/im/messages/${Uri.encodeComponent(id)}',
    model: ApiObject.new,
    body: tokenBody(),
  );

  Future<ApiResponse<ApiPage<CommentReplyNotification>>> commentReplies({
    int offset = 0,
    int limit = 20,
  }) => page(
    method: 'GET',
    path: '/api/im/comment-replies',
    listKey: 'list',
    totalKey: 'total',
    model: CommentReplyNotification.new,
    query: tokenQuery({'offset': offset, 'num': limit}),
  );

  Future<ApiResponse<ApiObject>> commentRepliesUnreadCount() =>
      _notificationUnread('comment-replies');

  Future<ApiResponse<ApiObject>> markCommentReplyRead(String id) =>
      _markNotificationRead('comment-replies', id);

  Future<ApiResponse<ApiObject>> markAllCommentRepliesRead() =>
      _markAllNotificationsRead('comment-replies');

  Future<ApiResponse<ApiPage<MentionNotification>>> mentions({
    int offset = 0,
    int limit = 20,
  }) => page(
    method: 'GET',
    path: '/api/im/mentions',
    listKey: 'list',
    totalKey: 'total',
    model: MentionNotification.new,
    query: tokenQuery({'offset': offset, 'num': limit}),
  );

  Future<ApiResponse<ApiObject>> mentionsUnreadCount() =>
      _notificationUnread('mentions');

  Future<ApiResponse<ApiObject>> markMentionRead(String id) =>
      _markNotificationRead('mentions', id);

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
