part of '../client.dart';

/// Web blog feed, detail, engagement, history, and creator endpoints.
class BlogService extends _ApiService {
  BlogService(super.client);

  /// Creates an infinite-loading pager for the latest blog feed.
  ApiPager<Blog> latestPager({
    int pageSize = 20,
    int? isGore,
    int preloadThreshold = 0,
    void Function()? onChanged,
    ApiItemKey<Blog>? itemKey,
  }) {
    OttohubCancellationToken? activeRequest;
    return ApiPager<Blog>(
      pageSize: pageSize,
      preloadThreshold: preloadThreshold,
      onChanged: onChanged,
      cancelInFlight: () => activeRequest?.cancel(),
      itemKey: itemKey ?? (blog) => blog.id,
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

  Future<ApiResponse<ApiPage<Blog>>> latest({
    int offset = 0,
    int limit = 20,
    int? isGore,
    OttohubCancellationToken? cancellationToken,
  }) => page(
    method: 'GET',
    path: '/api/blog/latest',
    listKey: 'blog_list',
    model: Blog.new,
    query: tokenQuery({'offset': offset, 'num': limit, 'is_gore': isGore}),
    cancellationToken: cancellationToken,
  );

  Future<ApiResponse<ApiPage<Blog>>> popular({
    required int timeLimit,
    int? timeStart,
    int offset = 0,
    int limit = 20,
    int? isGore,
  }) => page(
    method: 'GET',
    path: '/api/blog/popular',
    listKey: 'blog_list',
    model: Blog.new,
    query: tokenQuery({
      'time_limit': timeLimit,
      'time_start': timeStart,
      'offset': offset,
      'num': limit,
      'is_gore': isGore,
    }),
  );

  Future<ApiResponse<ApiPage<Blog>>> recommended({
    int offset = 0,
    int limit = 20,
    int? isGore,
  }) => page(
    method: 'GET',
    path: '/api/blog/recommend',
    listKey: 'blog_list',
    model: Blog.new,
    query: tokenQuery({'offset': offset, 'num': limit, 'is_gore': isGore}),
  );

  Future<ApiResponse<ApiPage<Blog>>> random({int limit = 1, int? isGore}) =>
      page(
        method: 'GET',
        path: '/api/blog/random',
        listKey: 'blog_list',
        model: Blog.new,
        query: tokenQuery({'num': limit, 'is_gore': isGore}),
      );

  Future<ApiResponse<ApiPage<Blog>>> search({
    required String searchTerm,
    int offset = 0,
    int limit = 20,
    JsonObject filters = const {},
  }) => page(
    method: 'GET',
    path: '/api/blog/search',
    listKey: 'blog_list',
    model: Blog.new,
    query: tokenQuery({
      'search_term': searchTerm,
      'offset': offset,
      'num': limit,
      ...filters,
    }),
  );

  Future<ApiResponse<Blog>> detail(String blogId) => object(
    method: 'GET',
    path: '/api/blog/${Uri.encodeComponent(blogId)}/detail',
    model: Blog.new,
    query: tokenQuery(null),
  );

  Future<ApiResponse<ApiPage<Blog>>> byUser(
    String userId, {
    int offset = 0,
    int limit = 20,
    JsonObject filters = const {},
  }) => page(
    method: 'GET',
    path: '/api/blog/users/${Uri.encodeComponent(userId)}/blogs',
    listKey: 'blog_list',
    model: Blog.new,
    query: tokenQuery({'offset': offset, 'num': limit, ...filters}),
  );

  Future<ApiResponse<ApiObject>> delete(String blogId) => object(
    method: 'DELETE',
    path: '/api/blog/${Uri.encodeComponent(blogId)}',
    model: ApiObject.new,
    body: tokenBody(),
  );

  Future<ApiResponse<ApiObject>> like(String blogId) => object(
    method: 'POST',
    path: '/api/blog/like/${Uri.encodeComponent(blogId)}',
    model: ApiObject.new,
    body: tokenBody(),
  );

  Future<ApiResponse<ApiObject>> favorite(String blogId) => object(
    method: 'POST',
    path: '/api/blog/favorite/${Uri.encodeComponent(blogId)}',
    model: ApiObject.new,
    body: tokenBody(),
  );

  Future<ApiResponse<ApiPage<Blog>>> favoriteList({
    int offset = 0,
    int limit = 20,
  }) => page(
    method: 'GET',
    path: '/api/blog/favorite-list',
    listKey: 'blog_list',
    model: Blog.new,
    query: tokenQuery({'offset': offset, 'num': limit}),
  );

  Future<ApiResponse<ApiPage<Blog>>> historyList({
    int offset = 0,
    int limit = 20,
  }) => page(
    method: 'GET',
    path: '/api/blog/history-list',
    listKey: 'blog_list',
    model: Blog.new,
    query: tokenQuery({'offset': offset, 'num': limit}),
  );

  Future<ApiResponse<ApiObject>> deleteHistory({
    Iterable<String>? blogIds,
    bool clearAll = false,
  }) => object(
    method: 'POST',
    path: '/api/blog/history-delete',
    model: ApiObject.new,
    body: tokenBody({
      if (blogIds != null) 'bids': blogIds.toList(),
      if (clearAll) 'clear_all': 1,
    }),
  );

  Future<ApiResponse<ApiObject>> loadForEdit(JsonObject fields) => object(
    method: 'POST',
    path: '/api/blog/load',
    model: ApiObject.new,
    body: tokenBody(fields),
    formEncoded: true,
  );

  Future<ApiResponse<ApiObject>> saveDraft(JsonObject fields) => object(
    method: 'POST',
    path: '/api/blog/save',
    model: ApiObject.new,
    body: tokenBody(fields),
    formEncoded: true,
  );

  Future<ApiResponse<ApiObject>> submit(JsonObject fields) => object(
    method: 'POST',
    path: '/api/blog/submit',
    model: ApiObject.new,
    body: tokenBody(fields),
    formEncoded: true,
  );

  Future<ApiResponse<ApiPage<Blog>>> manageList({
    int offset = 0,
    int limit = 20,
    JsonObject filters = const {},
  }) => page(
    method: 'GET',
    path: '/api/blog/manage-list',
    listKey: 'blog_list',
    model: Blog.new,
    query: tokenQuery({'offset': offset, 'num': limit, ...filters}),
  );

  Future<ApiResponse<Blog>> update(String blogId, JsonObject fields) => object(
    method: 'PUT',
    path: '/api/blog/${Uri.encodeComponent(blogId)}',
    model: Blog.new,
    body: tokenBody(fields),
  );
}

/// Mobile-only post routes confirmed against the official Android client.
class PostService extends _ApiService {
  PostService(super.client);

  /// Creates an infinite-loading pager for the mobile post feed.
  ApiPager<Post> latestPager({
    int pageSize = 20,
    int preloadThreshold = 0,
    void Function()? onChanged,
    ApiItemKey<Post>? itemKey,
  }) {
    OttohubCancellationToken? activeRequest;
    return ApiPager<Post>(
      pageSize: pageSize,
      preloadThreshold: preloadThreshold,
      onChanged: onChanged,
      cancelInFlight: () => activeRequest?.cancel(),
      itemKey: itemKey ?? (post) => post.id,
      loader: ({required offset, required limit}) {
        final cancellationToken = OttohubCancellationToken();
        activeRequest = cancellationToken;
        return latest(
          offset: offset,
          limit: limit,
          cancellationToken: cancellationToken,
        ).then((r) => r.data);
      },
    );
  }

  Future<ApiResponse<ApiPage<Post>>> latest({
    int offset = 0,
    int limit = 20,
    OttohubCancellationToken? cancellationToken,
  }) => _list('/api/posts/latest', 'post_list', {
    'offset': offset,
    'num': limit,
  }, cancellationToken: cancellationToken);

  Future<ApiResponse<ApiPage<Post>>> popular({
    required int timeLimit,
    int offset = 0,
    int limit = 20,
  }) => _list('/api/posts/popular', 'post_list', {
    'time_limit': timeLimit,
    'offset': offset,
    'num': limit,
  });

  Future<ApiResponse<ApiPage<Post>>> random({int limit = 1}) =>
      _list('/api/posts/random', 'post_list', {'num': limit});

  Future<ApiResponse<ApiPage<Post>>> feed({int offset = 0, int limit = 20}) =>
      _list('/api/posts/feed', 'post_list', {'offset': offset, 'num': limit});

  Future<ApiResponse<ApiPage<Post>>> search({
    required String searchTerm,
    int offset = 0,
    int limit = 20,
  }) => _list('/api/posts/search', 'post_list', {
    'search_term': searchTerm,
    'offset': offset,
    'num': limit,
  });

  Future<ApiResponse<ApiPage<Post>>> byUser(
    String userId, {
    int offset = 0,
    int limit = 20,
  }) => _list('/api/posts/user/${Uri.encodeComponent(userId)}', 'post_list', {
    'offset': offset,
    'num': limit,
  });

  Future<ApiResponse<ApiPage<Post>>> recommended({
    int offset = 0,
    int limit = 20,
  }) => _list('/api/posts/recommend', 'post_list', {
    'offset': offset,
    'num': limit,
  });

  Future<ApiResponse<ApiPage<Post>>> _list(
    String path,
    String listKey,
    Map<String, Object?> query, {
    OttohubCancellationToken? cancellationToken,
  }) => page(
    method: 'GET',
    path: path,
    listKey: listKey,
    model: Post.new,
    query: query,
    cancellationToken: cancellationToken,
  );
}
