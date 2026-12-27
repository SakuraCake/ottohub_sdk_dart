part of '../client.dart';

/// Video feeds, details, engagement, history, drafts, and staff endpoints.
class VideoService extends _ApiService {
  /// Creates the video API for [client]. See [OttohubClient.videos].
  VideoService(super.client);

  /// Creates an infinite-loading pager for the new-video feed.
  ApiPager<Video> newPager({
    int pageSize = 20,
    int? type,
    int preloadThreshold = 0,
    void Function()? onChanged,
    ApiItemKey<Video>? itemKey,
  }) {
    OttohubCancellationToken? activeRequest;
    return ApiPager<Video>(
      pageSize: pageSize,
      preloadThreshold: preloadThreshold,
      onChanged: onChanged,
      cancelInFlight: () => activeRequest?.cancel(),
      itemKey: itemKey ?? (video) => video.id,
      loader: ({required offset, required limit}) {
        final cancellationToken = OttohubCancellationToken();
        activeRequest = cancellationToken;
        return listNew(
          offset: offset,
          limit: limit,
          type: type,
          cancellationToken: cancellationToken,
        ).then((r) => r.data);
      },
    );
  }

  /// Loads the new-video feed, with an optional server-defined [type] filter.
  Future<ApiResponse<ApiPage<Video>>> listNew({
    int offset = 0,
    int limit = 20,
    int? type,
    OttohubCancellationToken? cancellationToken,
  }) => page(
    method: 'GET',
    path: '/api/video/new',
    listKey: 'video_list',
    model: Video.new,
    query: {'offset': offset, 'num': limit, 'type': type},
    cancellationToken: cancellationToken,
  );

  /// Loads popular videos for the server-defined [timeLimit] window.
  Future<ApiResponse<ApiPage<Video>>> popular({
    required int timeLimit,
    int? timeStart,
    int offset = 0,
    int limit = 20,
  }) => page(
    method: 'GET',
    path: '/api/video/popular',
    listKey: 'video_list',
    model: Video.new,
    query: tokenQuery({
      'time_limit': timeLimit,
      'time_start': timeStart,
      'offset': offset,
      'num': limit,
    }),
  );

  /// Loads a page of recommended videos.
  Future<ApiResponse<ApiPage<Video>>> recommended({
    int offset = 0,
    int limit = 20,
  }) => page(
    method: 'GET',
    path: '/api/video/recommend',
    listKey: 'video_list',
    model: Video.new,
    query: tokenQuery({'offset': offset, 'num': limit}),
  );

  /// Loads the video feed used by the Android client.
  Future<ApiResponse<ApiPage<Video>>> feed({
    int offset = 0,
    int limit = 20,
    JsonObject filters = const {},
  }) => page(
    method: 'GET',
    path: '/api/video/feed',
    listKey: 'video_list',
    model: Video.new,
    query: tokenQuery({'offset': offset, 'num': limit, ...filters}),
  );

  /// Requests up to [limit] random videos.
  Future<ApiResponse<ApiPage<Video>>> random({
    int limit = 1,
    Iterable<String>? exclude,
  }) => page(
    method: 'GET',
    path: '/api/video/random',
    listKey: 'video_list',
    model: Video.new,
    query: {'num': limit, if (exclude != null) 'exclude': exclude.join(',')},
  );

  /// Lists videos in the category identified by [type].
  Future<ApiResponse<ApiPage<Video>>> category({
    required String type,
    int offset = 0,
    int limit = 20,
  }) => page(
    method: 'GET',
    path: '/api/video/category/${Uri.encodeComponent(type)}',
    listKey: 'video_list',
    model: Video.new,
    query: tokenQuery({'offset': offset, 'num': limit}),
  );

  /// Searches videos for [searchTerm] with offset pagination.
  Future<ApiResponse<ApiPage<Video>>> search({
    required String searchTerm,
    int offset = 0,
    int limit = 20,
    JsonObject filters = const {},
  }) => page(
    method: 'GET',
    path: '/api/video/search',
    listKey: 'video_list',
    model: Video.new,
    query: {
      'search_term': searchTerm,
      'offset': offset,
      'num': limit,
      ...filters,
    },
  );

  /// Reads a video by [videoId].
  ///
  /// Set [noHistory] to request details without recording a history entry.
  Future<ApiResponse<Video>> detail(String videoId, {bool noHistory = false}) =>
      object(
        method: 'GET',
        path: '/api/video/${Uri.encodeComponent(videoId)}',
        model: Video.new,
        query: tokenQuery({'no_history': noHistory ? 1 : null}),
      );

  /// Lists videos related to [videoId].
  Future<ApiResponse<ApiPage<Video>>> related(
    String videoId, {
    int offset = 0,
    int limit = 20,
  }) => page(
    method: 'GET',
    path: '/api/video/related/${Uri.encodeComponent(videoId)}',
    listKey: 'video_list',
    model: Video.new,
    query: {'offset': offset, 'num': limit},
  );

  /// Lists videos published by [userId].
  Future<ApiResponse<ApiPage<Video>>> byUser(
    String userId, {
    int offset = 0,
    int limit = 20,
    JsonObject filters = const {},
  }) => page(
    method: 'GET',
    path: '/api/video/user/${Uri.encodeComponent(userId)}',
    listKey: 'video_list',
    model: Video.new,
    query: tokenQuery({'offset': offset, 'num': limit, ...filters}),
  );

  /// Sends a like action for [videoId] as the current account.
  Future<ApiResponse<ApiObject>> like(String videoId) => object(
    method: 'POST',
    path: '/api/video/like/${Uri.encodeComponent(videoId)}',
    model: ApiObject.new,
    body: tokenBody(),
  );

  /// Sends a favorite action for [videoId] as the current account.
  Future<ApiResponse<ApiObject>> favorite(String videoId) => object(
    method: 'POST',
    path: '/api/video/favorite/${Uri.encodeComponent(videoId)}',
    model: ApiObject.new,
    body: tokenBody(),
  );

  /// Lists the current account's favorited videos.
  Future<ApiResponse<ApiPage<Video>>> favoriteList({
    int offset = 0,
    int limit = 20,
  }) => page(
    method: 'GET',
    path: '/api/video/favorite-list',
    listKey: 'video_list',
    model: Video.new,
    query: tokenQuery({'offset': offset, 'num': limit}),
  );

  /// Lists the current account's video viewing history.
  Future<ApiResponse<ApiPage<Video>>> historyList({
    int offset = 0,
    int limit = 20,
  }) => page(
    method: 'GET',
    path: '/api/video/history-list',
    listKey: 'video_list',
    model: Video.new,
    query: tokenQuery({'offset': offset, 'num': limit}),
  );

  /// Removes entries for [videoIds] or clears video history with [clearAll].
  Future<ApiResponse<ApiObject>> deleteHistory({
    Iterable<String>? videoIds,
    bool clearAll = false,
  }) => object(
    method: 'POST',
    path: '/api/video/history-delete',
    model: ApiObject.new,
    body: tokenBody({
      if (videoIds != null) 'vids': videoIds.toList(),
      if (clearAll) 'clear_all': 1,
    }),
  );

  /// Records the playback position [lastWatchSecond] in seconds for [videoId].
  Future<ApiResponse<ApiObject>> recordWatchPosition({
    required String videoId,
    required num lastWatchSecond,
  }) => object(
    method: 'POST',
    path: '/api/video/watch-history',
    model: ApiObject.new,
    body: tokenBody({'vid': videoId, 'last_watch_second': lastWatchSecond}),
  );

  /// Lists videos in the current account's creator dashboard.
  Future<ApiResponse<ApiPage<Video>>> manageList({
    int offset = 0,
    int limit = 20,
    JsonObject filters = const {},
  }) => page(
    method: 'GET',
    path: '/api/video/manage-list',
    listKey: 'video_list',
    model: Video.new,
    query: tokenQuery({'offset': offset, 'num': limit, ...filters}),
  );

  /// Deletes the video identified by [videoId].
  Future<ApiResponse<ApiObject>> delete(String videoId) => object(
    method: 'DELETE',
    path: '/api/video/${Uri.encodeComponent(videoId)}',
    model: ApiObject.new,
    body: tokenBody(),
  );

  /// Lists the current account's video drafts.
  ///
  /// A single draft object from the web endpoint is returned as a one-item page.
  Future<ApiResponse<ApiPage<ApiObject>>> drafts({
    int offset = 0,
    int limit = 20,
  }) => page(
    method: 'GET',
    path: '/api/video/draft',
    listKey: 'draft_list',
    singletonKeys: const [
      'draft_id',
      'title',
      'intro',
      'video_url',
      'cover_url',
    ],
    model: ApiObject.new,
    query: tokenQuery({'offset': offset, 'num': limit}),
  );

  /// Creates a video draft from [fields].
  Future<ApiResponse<ApiObject>> createDraft(JsonObject fields) => object(
    method: 'POST',
    path: '/api/video/draft',
    model: ApiObject.new,
    body: tokenBody(fields),
  );

  /// Updates a video draft using [fields].
  Future<ApiResponse<ApiObject>> updateDraft(JsonObject fields) => object(
    method: 'PUT',
    path: '/api/video/draft',
    model: ApiObject.new,
    body: tokenBody(fields),
  );

  /// Deletes the video draft identified in [fields].
  Future<ApiResponse<ApiObject>> deleteDraft(JsonObject fields) => object(
    method: 'DELETE',
    path: '/api/video/draft',
    model: ApiObject.new,
    body: tokenBody(fields),
  );

  /// Submits a video draft for publication using [fields].
  Future<ApiResponse<ApiObject>> publishDraft(JsonObject fields) => object(
    method: 'POST',
    path: '/api/video/draft/publish',
    model: ApiObject.new,
    body: tokenBody(fields),
  );

  /// Lists staff credited on [videoId].
  Future<ApiResponse<ApiPage<ApiObject>>> staff(String videoId) => page(
    method: 'GET',
    path: '/api/video/staff/${Uri.encodeComponent(videoId)}',
    listKey: 'staff',
    model: ApiObject.new,
    query: tokenQuery(null),
  );

  /// Updates the staff assignments for [videoId] using [staff].
  Future<ApiResponse<ApiObject>> updateStaff(
    String videoId,
    JsonObject staff,
  ) => object(
    method: 'PUT',
    path: '/api/video/${Uri.encodeComponent(videoId)}/staff',
    model: ApiObject.new,
    body: tokenBody({'staff': staff}),
  );

  /// Lists video staff invitations for the current account.
  Future<ApiResponse<ApiPage<StaffInvite>>> staffInvites({
    int offset = 0,
    int limit = 20,
  }) => page(
    method: 'GET',
    path: '/api/video/staff/invites',
    listKey: 'invite_list',
    model: StaffInvite.new,
    query: tokenQuery({'offset': offset, 'num': limit}),
  );

  /// Sends an `accept`, `reject`, or `reinvite` [action] for [inviteId].
  Future<ApiResponse<ApiObject>> respondToStaffInvite(
    String inviteId, {
    required String action,
    String? role,
  }) {
    if (!const {'accept', 'reject', 'reinvite'}.contains(action)) {
      throw ArgumentError.value(action, 'action');
    }
    return object(
      method: 'PUT',
      path: '/api/video/staff/${Uri.encodeComponent(inviteId)}/$action',
      model: ApiObject.new,
      body: tokenBody({'role': ?role}),
    );
  }
}
