part of '../client.dart';

/// User following, timeline, auto-reply, and block endpoints.
class FollowingService extends _ApiService {
  FollowingService(super.client);

  Future<ApiResponse<ApiPage<User>>> followingUsers(
    String userId, {
    int offset = 0,
    int limit = 20,
  }) => page(
    method: 'GET',
    path: '/api/following/list/${Uri.encodeComponent(userId)}',
    listKey: 'user_list',
    model: User.new,
    query: tokenQuery({'offset': offset, 'num': limit}),
  );

  Future<ApiResponse<ApiPage<User>>> fans(
    String userId, {
    int offset = 0,
    int limit = 20,
  }) => page(
    method: 'GET',
    path: '/api/following/fans/${Uri.encodeComponent(userId)}',
    listKey: 'user_list',
    model: User.new,
    query: tokenQuery({'offset': offset, 'num': limit}),
  );

  /// Followed creators ordered by recent activity on the following page.
  Future<ApiResponse<ApiPage<User>>> activeUsers(
    String userId, {
    int offset = 0,
    int limit = 24,
  }) => page(
    method: 'GET',
    path: '/api/following/active/${Uri.encodeComponent(userId)}',
    listKey: 'user_list',
    model: User.new,
    query: {'offset': offset, 'num': limit},
  );

  /// Mixed posts and videos from a single creator.
  Future<ApiResponse<ApiPage<ApiObject>>> timelineForUser(
    String userId, {
    int offset = 0,
    int limit = 20,
  }) => page(
    method: 'GET',
    path: '/api/following/timeline/${Uri.encodeComponent(userId)}',
    listKey: 'timeline_list',
    alternateListKey: 'content_list',
    model: ApiObject.new,
    query: {'offset': offset, 'num': limit},
  );

  Future<ApiResponse<ApiPage<ApiObject>>> active(
    String userId, {
    int offset = 0,
    int limit = 20,
  }) => page(
    method: 'GET',
    path: '/api/following/active/${Uri.encodeComponent(userId)}',
    listKey: 'content_list',
    alternateListKey: 'user_list',
    model: ApiObject.new,
    query: {'offset': offset, 'num': limit},
  );

  Future<ApiResponse<ApiPage<ApiObject>>> timeline({
    int offset = 0,
    int limit = 20,
  }) => page(
    method: 'GET',
    path: '/api/following/timeline',
    listKey: 'timeline_list',
    alternateListKey: 'content_list',
    model: ApiObject.new,
    query: tokenQuery({'offset': offset, 'num': limit}),
  );

  Future<ApiResponse<ApiObject>> timelineItem(String itemId) => object(
    method: 'GET',
    path: '/api/following/timeline/${Uri.encodeComponent(itemId)}',
    model: ApiObject.new,
  );

  Future<ApiResponse<ApiObject>> followUser(String userId) => object(
    method: 'POST',
    path: '/api/following/follow/${Uri.encodeComponent(userId)}',
    model: ApiObject.new,
    body: tokenBody(),
  );

  Future<ApiResponse<ApiObject>> followStatus(String userId) => object(
    method: 'GET',
    path: '/api/following/status/${Uri.encodeComponent(userId)}',
    model: ApiObject.new,
    query: tokenQuery(null),
  );

  Future<ApiResponse<ApiObject>> getAutoReply() => object(
    method: 'GET',
    path: '/api/following/auto_reply',
    model: ApiObject.new,
    query: tokenQuery(null),
  );

  Future<ApiResponse<ApiObject>> updateAutoReply(JsonObject fields) => object(
    method: 'PUT',
    path: '/api/following/auto_reply',
    model: ApiObject.new,
    body: tokenBody(fields),
  );

  Future<ApiResponse<ApiObject>> deleteAutoReply() => object(
    method: 'DELETE',
    path: '/api/following/auto_reply',
    model: ApiObject.new,
    body: tokenBody(),
  );

  Future<ApiResponse<ApiObject>> blockStatus(String userId) => object(
    method: 'GET',
    path: '/api/block/status/${Uri.encodeComponent(userId)}',
    model: ApiObject.new,
    query: tokenQuery(null),
  );

  Future<ApiResponse<ApiObject>> blockUser({
    required String userId,
    String? reason,
    bool? reasonVisible,
  }) => object(
    method: 'POST',
    path: '/api/block',
    model: ApiObject.new,
    body: tokenBody({
      'blocked_id': userId,
      'reason': reason,
      'reason_visible': reasonVisible,
    }),
  );

  Future<ApiResponse<ApiObject>> unblockUser(String userId) => object(
    method: 'DELETE',
    path: '/api/block/${Uri.encodeComponent(userId)}',
    model: ApiObject.new,
    body: tokenBody(),
  );

  Future<ApiResponse<ApiPage<User>>> blockList({
    int offset = 0,
    int limit = 20,
  }) => page(
    method: 'GET',
    path: '/api/block/list',
    listKey: 'user_list',
    model: User.new,
    query: tokenQuery({'offset': offset, 'num': limit}),
  );

  Future<ApiResponse<ApiPage<User>>> blockedByList({
    int offset = 0,
    int limit = 20,
  }) => page(
    method: 'GET',
    path: '/api/block/blocked/list',
    listKey: 'user_list',
    model: User.new,
    query: tokenQuery({'offset': offset, 'num': limit}),
  );

  Future<ApiResponse<ApiPage<ApiObject>>> channelTimeline({
    int offset = 0,
    int limit = 20,
  }) => page(
    method: 'GET',
    path: '/api/channel/following/timeline',
    listKey: 'content_list',
    model: ApiObject.new,
    query: tokenQuery({'offset': offset, 'num': limit}),
  );
}
