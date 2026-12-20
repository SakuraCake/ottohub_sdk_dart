part of '../client.dart';

/// Web blog feed, detail, engagement, history, and creator endpoints.
class BlogService extends _ApiService {
  /// Creates the web blog API for [client]. See [OttohubClient.blogs].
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

  /// Loads the latest web blogs using offset pagination.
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

  /// Loads popular blogs for the server-defined [timeLimit] window.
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

  /// Loads a page of recommended web blogs.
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

  /// Requests up to [limit] random web blogs.
  Future<ApiResponse<ApiPage<Blog>>> random({int limit = 1, int? isGore}) =>
      page(
        method: 'GET',
        path: '/api/blog/random',
        listKey: 'blog_list',
        model: Blog.new,
        query: tokenQuery({'num': limit, 'is_gore': isGore}),
      );

  /// Searches web blogs for [searchTerm] with offset pagination.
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

  /// Reads the details of the blog identified by [blogId].
  Future<ApiResponse<Blog>> detail(String blogId) => object(
    method: 'GET',
    path: '/api/blog/${Uri.encodeComponent(blogId)}/detail',
    model: Blog.new,
    query: tokenQuery(null),
  );

  /// Lists web blogs published by [userId].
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

  /// Deletes the blog identified by [blogId].
  Future<ApiResponse<ApiObject>> delete(String blogId) => object(
    method: 'DELETE',
    path: '/api/blog/${Uri.encodeComponent(blogId)}',
    model: ApiObject.new,
    body: tokenBody(),
  );

  /// Sends a like action for [blogId] as the current account.
  Future<ApiResponse<ApiObject>> like(String blogId) => object(
    method: 'POST',
    path: '/api/blog/like/${Uri.encodeComponent(blogId)}',
    model: ApiObject.new,
    body: tokenBody(),
  );

  /// Sends a favorite action for [blogId] as the current account.
  Future<ApiResponse<ApiObject>> favorite(String blogId) => object(
    method: 'POST',
    path: '/api/blog/favorite/${Uri.encodeComponent(blogId)}',
    model: ApiObject.new,
    body: tokenBody(),
  );

  /// Lists the current account's favorited blogs.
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

  /// Lists the current account's blog reading history.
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

  /// Removes blog history entries by ID or clears the history with [clearAll].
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

  /// Loads an editable blog or draft using the identifiers in [fields].
  Future<ApiResponse<ApiObject>> loadForEdit(JsonObject fields) => object(
    method: 'POST',
    path: '/api/blog/load',
    model: ApiObject.new,
    body: tokenBody(fields),
    formEncoded: true,
  );

  /// Saves a blog draft using [fields].
  Future<ApiResponse<ApiObject>> saveDraft(JsonObject fields) => object(
    method: 'POST',
    path: '/api/blog/save',
    model: ApiObject.new,
    body: tokenBody(fields),
    formEncoded: true,
  );

  /// Submits a blog for publication using [fields].
  Future<ApiResponse<ApiObject>> submit(JsonObject fields) => object(
    method: 'POST',
    path: '/api/blog/submit',
    model: ApiObject.new,
    body: tokenBody(fields),
    formEncoded: true,
  );

  /// Lists blogs in the current account's creator dashboard.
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

  /// Updates the blog identified by [blogId] with [fields].
  Future<ApiResponse<Blog>> update(String blogId, JsonObject fields) => object(
    method: 'PUT',
    path: '/api/blog/${Uri.encodeComponent(blogId)}',
    model: Blog.new,
    body: tokenBody(fields),
  );
}

/// Mobile-only post routes confirmed against the official Android client.
class PostService extends _ApiService {
  /// Creates the mobile post API for [client]. See [OttohubClient.posts].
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

  /// Loads the latest entries from the mobile post feed.
  Future<ApiResponse<ApiPage<Post>>> latest({
    int offset = 0,
    int limit = 20,
    OttohubCancellationToken? cancellationToken,
  }) => _list('/api/posts/latest', 'post_list', {
    'offset': offset,
    'num': limit,
  }, cancellationToken: cancellationToken);

  /// Loads popular mobile posts for the server-defined [timeLimit] window.
  Future<ApiResponse<ApiPage<Post>>> popular({
    required int timeLimit,
    int offset = 0,
    int limit = 20,
  }) => _list('/api/posts/popular', 'post_list', {
    'time_limit': timeLimit,
    'offset': offset,
    'num': limit,
  });

  /// Requests up to [limit] random mobile posts.
  Future<ApiResponse<ApiPage<Post>>> random({int limit = 1}) =>
      _list('/api/posts/random', 'post_list', {'num': limit});

  /// Loads a page from the mobile post feed.
  Future<ApiResponse<ApiPage<Post>>> feed({int offset = 0, int limit = 20}) =>
      _list('/api/posts/feed', 'post_list', {'offset': offset, 'num': limit});

  /// Searches mobile posts for [searchTerm] with offset pagination.
  Future<ApiResponse<ApiPage<Post>>> search({
    required String searchTerm,
    int offset = 0,
    int limit = 20,
  }) => _list('/api/posts/search', 'post_list', {
    'search_term': searchTerm,
    'offset': offset,
    'num': limit,
  });

  /// Lists mobile posts published by [userId].
  Future<ApiResponse<ApiPage<Post>>> byUser(
    String userId, {
    int offset = 0,
    int limit = 20,
  }) => _list('/api/posts/user/${Uri.encodeComponent(userId)}', 'post_list', {
    'offset': offset,
    'num': limit,
  });

  /// Loads a page of recommended mobile posts.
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
