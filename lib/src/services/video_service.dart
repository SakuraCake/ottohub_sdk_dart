part of '../client.dart';

/// Video feeds, details, engagement, history, drafts, and staff endpoints.
class VideoService extends _ApiService {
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

  /// Mobile feed endpoint confirmed by anonymous read-only probing.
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

  Future<ApiResponse<Video>> detail(String videoId, {bool noHistory = false}) =>
      object(
        method: 'GET',
        path: '/api/video/${Uri.encodeComponent(videoId)}',
        model: Video.new,
        query: tokenQuery({'no_history': noHistory ? 1 : null}),
      );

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

  Future<ApiResponse<ApiObject>> like(String videoId) => object(
    method: 'POST',
    path: '/api/video/like/${Uri.encodeComponent(videoId)}',
    model: ApiObject.new,
    body: tokenBody(),
  );

  Future<ApiResponse<ApiObject>> favorite(String videoId) => object(
    method: 'POST',
    path: '/api/video/favorite/${Uri.encodeComponent(videoId)}',
    model: ApiObject.new,
    body: tokenBody(),
  );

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

  Future<ApiResponse<ApiObject>> recordWatchPosition({
    required String videoId,
    required num lastWatchSecond,
  }) => object(
    method: 'POST',
    path: '/api/video/watch-history',
    model: ApiObject.new,
    body: tokenBody({'vid': videoId, 'last_watch_second': lastWatchSecond}),
  );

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

  Future<ApiResponse<ApiObject>> delete(String videoId) => object(
    method: 'DELETE',
    path: '/api/video/${Uri.encodeComponent(videoId)}',
    model: ApiObject.new,
    body: tokenBody(),
  );

  /// Accepts the web single-draft response as well as paged draft lists.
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

  Future<ApiResponse<ApiObject>> createDraft(JsonObject fields) => object(
    method: 'POST',
    path: '/api/video/draft',
    model: ApiObject.new,
    body: tokenBody(fields),
  );

  Future<ApiResponse<ApiObject>> updateDraft(JsonObject fields) => object(
    method: 'PUT',
    path: '/api/video/draft',
    model: ApiObject.new,
    body: tokenBody(fields),
  );

  Future<ApiResponse<ApiObject>> deleteDraft(JsonObject fields) => object(
    method: 'DELETE',
    path: '/api/video/draft',
    model: ApiObject.new,
    body: tokenBody(fields),
  );

  Future<ApiResponse<ApiObject>> publishDraft(JsonObject fields) => object(
    method: 'POST',
    path: '/api/video/draft/publish',
    model: ApiObject.new,
    body: tokenBody(fields),
  );

  Future<ApiResponse<ApiPage<ApiObject>>> staff(String videoId) => page(
    method: 'GET',
    path: '/api/video/staff/${Uri.encodeComponent(videoId)}',
    listKey: 'staff',
    model: ApiObject.new,
    query: tokenQuery(null),
  );

  Future<ApiResponse<ApiObject>> updateStaff(
    String videoId,
    JsonObject staff,
  ) => object(
    method: 'PUT',
    path: '/api/video/${Uri.encodeComponent(videoId)}/staff',
    model: ApiObject.new,
    body: tokenBody({'staff': staff}),
  );

  Future<ApiResponse<ApiPage<ApiObject>>> staffInvites({
    int offset = 0,
    int limit = 20,
  }) => page(
    method: 'GET',
    path: '/api/video/staff/invites',
    listKey: 'invite_list',
    model: ApiObject.new,
    query: tokenQuery({'offset': offset, 'num': limit}),
  );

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
