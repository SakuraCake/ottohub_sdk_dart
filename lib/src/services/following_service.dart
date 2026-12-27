part of '../client.dart';

/// User following, timeline, auto-reply, and block endpoints.
class FollowingService extends _ApiService {
  /// Creates the following API for [client]. See [OttohubClient.following].
  FollowingService(super.client);

  /// Lists accounts followed by [userId].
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

  /// Lists accounts that follow [userId].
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

  /// Lists active followed creators as generic objects. See [activeUsers] for
  /// typed records.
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

  /// Loads the signed-in account's mixed timeline of posts and videos.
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

  /// Reads the generic payload returned by the legacy timeline lookup.
  ///
  /// Use [timelineForUser] to decode a creator's timeline as a page of items.
  Future<ApiResponse<ApiObject>> timelineItem(String itemId) => object(
    method: 'GET',
    path: '/api/following/timeline/${Uri.encodeComponent(itemId)}',
    model: ApiObject.new,
  );

  /// Requests a change to the current account's follow status for [userId].
  Future<ApiResponse<ApiObject>> followUser(String userId) => object(
    method: 'POST',
    path: '/api/following/follow/${Uri.encodeComponent(userId)}',
    model: ApiObject.new,
    body: tokenBody(),
  );

  /// Reads the current account's follow status for [userId].
  Future<ApiResponse<ApiObject>> followStatus(String userId) => object(
    method: 'GET',
    path: '/api/following/status/${Uri.encodeComponent(userId)}',
    model: ApiObject.new,
    query: tokenQuery(null),
  );

  /// Reads the current account's following auto-reply settings.
  Future<ApiResponse<FollowingAutoReply>> getAutoReply() => object(
    method: 'GET',
    path: '/api/following/auto_reply',
    model: FollowingAutoReply.new,
    query: tokenQuery(null),
  );

  /// Saves the reply sent to new followers, retaining the text when disabled.
  Future<ApiResponse<FollowingAutoReply>> setAutoReply({
    required bool enabled,
    required String message,
  }) {
    if (enabled && message.trim().isEmpty) {
      throw ArgumentError('An enabled auto-reply requires a message.');
    }
    if (message.length > FollowingAutoReply.maxLength) {
      throw ArgumentError('Auto-reply exceeds the 222 UTF-16 code unit limit.');
    }
    return updateAutoReply({'enabled': enabled ? 1 : 0, 'message': message});
  }

  /// Sends raw configuration fields. Prefer [setAutoReply] for validated input.
  Future<ApiResponse<FollowingAutoReply>> updateAutoReply(JsonObject fields) =>
      object(
        method: 'PUT',
        path: '/api/following/auto_reply',
        model: FollowingAutoReply.new,
        body: tokenBody(fields),
      );

  /// Removes the current account's following auto-reply settings.
  Future<ApiResponse<FollowingAutoReply>> deleteAutoReply() => object(
    method: 'DELETE',
    path: '/api/following/auto_reply',
    model: FollowingAutoReply.new,
    body: tokenBody(),
  );

  /// Reads the current account's block status for [userId].
  Future<ApiResponse<ApiObject>> blockStatus(String userId) => object(
    method: 'GET',
    path: '/api/block/status/${Uri.encodeComponent(userId)}',
    model: ApiObject.new,
    query: tokenQuery(null),
  );

  /// Blocks [userId] for the current account, with an optional [reason].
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

  /// Removes [userId] from the current account's block list.
  Future<ApiResponse<ApiObject>> unblockUser(String userId) => object(
    method: 'DELETE',
    path: '/api/block/${Uri.encodeComponent(userId)}',
    model: ApiObject.new,
    body: tokenBody(),
  );

  /// Lists users blocked by the current account.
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

  /// Lists users who have blocked the current account.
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

  /// Loads the timeline of channels followed by the current account.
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
