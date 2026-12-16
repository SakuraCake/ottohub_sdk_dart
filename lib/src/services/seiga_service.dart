part of '../client.dart';

/// Static-image APIs observed in the web client and verified mobile routes.
class SeigaService extends _ApiService {
  SeigaService(super.client);

  /// Creates an infinite-loading pager for the latest static-image feed.
  ApiPager<Seiga> latestPager({
    int pageSize = 20,
    int? isGore,
    int preloadThreshold = 0,
    void Function()? onChanged,
    ApiItemKey<Seiga>? itemKey,
  }) {
    OttohubCancellationToken? activeRequest;
    return ApiPager<Seiga>(
      pageSize: pageSize,
      preloadThreshold: preloadThreshold,
      onChanged: onChanged,
      cancelInFlight: () => activeRequest?.cancel(),
      itemKey: itemKey ?? (seiga) => seiga.id,
      loader: ({required offset, required limit}) {
        final cancellationToken = OttohubCancellationToken();
        activeRequest = cancellationToken;
        return latest(
          offset: offset,
          limit: limit,
          isGore: isGore,
          cancellationToken: cancellationToken,
        ).then((r) => r.data);
      },
    );
  }

  Future<ApiResponse<ApiPage<Seiga>>> latest({
    int offset = 0,
    int limit = 20,
    int? isGore,
    OttohubCancellationToken? cancellationToken,
  }) => page(
    method: 'GET',
    path: '/api/seiga/new',
    listKey: 'seiga_list',
    model: Seiga.new,
    query: tokenQuery({'offset': offset, 'num': limit, 'is_gore': isGore}),
    cancellationToken: cancellationToken,
  );

  Future<ApiResponse<Seiga>> detail(String seigaId) => object(
    method: 'GET',
    path: '/api/seiga/${Uri.encodeComponent(seigaId)}',
    model: Seiga.new,
    query: tokenQuery(null),
  );

  Future<ApiResponse<ApiPage<Seiga>>> popular({
    int offset = 0,
    int limit = 20,
  }) => _page('/api/seiga/popular', 'seiga_list', {
    'offset': offset,
    'num': limit,
  });

  Future<ApiResponse<ApiPage<Seiga>>> hall({int offset = 0, int limit = 20}) =>
      _page('/api/seiga/hall', 'seiga_list', {'offset': offset, 'num': limit});

  Future<ApiResponse<ApiPage<Seiga>>> search({
    required String searchTerm,
    int offset = 0,
    int limit = 20,
  }) => _page('/api/seiga/search', 'seiga_list', {
    'search_term': searchTerm,
    'offset': offset,
    'num': limit,
  });

  Future<ApiResponse<ApiPage<Seiga>>> related(
    String seigaId, {
    int offset = 0,
    int limit = 20,
  }) => _page(
    '/api/seiga/related/${Uri.encodeComponent(seigaId)}',
    'seiga_list',
    {'offset': offset, 'num': limit},
  );

  Future<ApiResponse<ApiPage<Seiga>>> byUser(
    String userId, {
    int offset = 0,
    int limit = 20,
  }) => _page('/api/seiga/user/${Uri.encodeComponent(userId)}', 'seiga_list', {
    'offset': offset,
    'num': limit,
  });

  Future<ApiResponse<ApiPage<ApiObject>>> popularTags({int limit = 20}) => page(
    method: 'GET',
    path: '/api/seiga/tags/popular',
    listKey: 'tag_list',
    model: ApiObject.new,
    query: {'num': limit},
  );

  Future<ApiResponse<ApiPage<ApiObject>>> publicClips({
    int offset = 0,
    int limit = 20,
  }) => page(
    method: 'GET',
    path: '/api/seiga/clips/public',
    listKey: 'clip_list',
    model: ApiObject.new,
    query: {'offset': offset, 'num': limit},
  );

  Future<ApiResponse<ApiPage<Seiga>>> ranking({
    int offset = 0,
    int limit = 20,
  }) => _page('/api/seiga/ranking', 'seiga_list', {
    'offset': offset,
    'num': limit,
  });

  Future<ApiResponse<ApiPage<Seiga>>> followingTimeline({
    int offset = 0,
    int limit = 20,
  }) => _page('/api/seiga/following/timeline', 'seiga_list', {
    'offset': offset,
    'num': limit,
    if (client.token != null) 'token': client.token,
  });

  Future<ApiResponse<ApiPage<Seiga>>> historyList({
    int offset = 0,
    int limit = 20,
  }) => _page('/api/seiga/history-list', 'seiga_list', {
    'offset': offset,
    'num': limit,
    if (client.token != null) 'token': client.token,
  });

  Future<ApiResponse<ApiPage<Seiga>>> manageList({
    int offset = 0,
    int limit = 20,
    JsonObject filters = const {},
  }) => _page('/api/seiga/manage-list', 'seiga_list', {
    'offset': offset,
    'num': limit,
    ...filters,
    if (client.token != null) 'token': client.token,
  });

  Future<ApiResponse<ApiPage<ApiObject>>> clips({
    int offset = 0,
    int limit = 20,
  }) => page(
    method: 'GET',
    path: '/api/seiga/clips',
    listKey: 'clip_list',
    model: ApiObject.new,
    query: tokenQuery({'offset': offset, 'num': limit}),
  );

  Future<ApiResponse<ApiPage<Seiga>>> _page(
    String path,
    String listKey,
    Map<String, Object?> query,
  ) => page(
    method: 'GET',
    path: path,
    listKey: listKey,
    model: Seiga.new,
    query: query,
  );
}
