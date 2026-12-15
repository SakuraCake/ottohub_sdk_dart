part of '../client.dart';

/// Private conversations, system messages, replies, and mentions.
class MessageService extends _ApiService {
  MessageService(super.client);

  Future<ApiResponse<ApiPage<User>>> conversations({
    int offset = 0,
    int limit = 20,
  }) => page(
    method: 'GET',
    path: '/api/im/conversations',
    listKey: 'user_list',
    model: User.new,
    query: tokenQuery({'offset': offset, 'num': limit}),
  );

  Future<ApiResponse<ApiPage<ApiObject>>> conversationMessages(
    String userId, {
    int offset = 0,
    int limit = 20,
  }) => page(
    method: 'GET',
    path: '/api/im/conversations/${Uri.encodeComponent(userId)}/messages',
    listKey: 'messages',
    model: ApiObject.new,
    query: tokenQuery({'offset': offset, 'num': limit}),
  );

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

  Future<ApiResponse<ApiPage<ApiObject>>> systemMessages({
    int offset = 0,
    int limit = 20,
  }) => page(
    method: 'GET',
    path: '/api/im/messages',
    listKey: 'messages',
    model: ApiObject.new,
    query: tokenQuery({'offset': offset, 'num': limit}),
  );

  Future<ApiResponse<ApiObject>> deleteSystemMessage(String id) => object(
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
