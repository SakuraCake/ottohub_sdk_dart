part of '../client.dart';

/// Video and blog collection endpoints.
class CollectionService extends _ApiService {
  /// Creates the collection API for [client]. See [OttohubClient.collections].
  CollectionService(super.client);

  /// Lists the collection names belonging to [userId].
  ///
  /// Use `videos` or `blogs` for [type].
  Future<ApiResponse<ApiPage<String>>> collections({
    required String type,
    required String userId,
  }) {
    _checkType(type);
    return call(
      method: 'GET',
      path: '/api/collection/$type/collections',
      query: {'uid': userId},
      decode: (value) {
        if (value is! Map) {
          throw const FormatException('Expected a collection response object.');
        }
        final data = asJsonObject(value);
        final rawList = data['collection_list'];
        if (client.options.jsonParsingMode == JsonParsingMode.strict &&
            rawList is! List) {
          throw const FormatException(
            'Expected "collection_list" to be a list.',
          );
        }
        if (rawList is! List) return const ApiPage<String>(items: []);
        if (client.options.jsonParsingMode == JsonParsingMode.strict &&
            rawList.any((item) => item is! String)) {
          throw const FormatException(
            'Expected collection names to be strings.',
          );
        }
        return ApiPage<String>(
          items: rawList.whereType<String>().toList(growable: false),
        );
      },
    );
  }

  /// Lists generic items in [userId]'s named [collection].
  ///
  /// Use `videos` or `blogs` for [type], or call [videoItems] or [blogItems]
  /// for typed records.
  Future<ApiResponse<ApiPage<ApiObject>>> items({
    required String type,
    required String userId,
    required String collection,
    int offset = 0,
    int limit = 20,
  }) {
    _checkType(type);
    return _items(
      type: type,
      userId: userId,
      collection: collection,
      offset: offset,
      limit: limit,
      model: type == 'videos' ? CollectionVideo.new : CollectionBlog.new,
    );
  }

  /// Loads video entries from a collection as typed [CollectionVideo] models.
  Future<ApiResponse<ApiPage<CollectionVideo>>> videoItems({
    required String userId,
    required String collection,
    int offset = 0,
    int limit = 20,
  }) => _items(
    type: 'videos',
    userId: userId,
    collection: collection,
    offset: offset,
    limit: limit,
    model: CollectionVideo.new,
  );

  /// Loads blog entries from a collection as typed [CollectionBlog] models.
  Future<ApiResponse<ApiPage<CollectionBlog>>> blogItems({
    required String userId,
    required String collection,
    int offset = 0,
    int limit = 20,
  }) => _items(
    type: 'blogs',
    userId: userId,
    collection: collection,
    offset: offset,
    limit: limit,
    model: CollectionBlog.new,
  );

  Future<ApiResponse<ApiPage<T>>> _items<T extends ApiObject>({
    required String type,
    required String userId,
    required String collection,
    required _ModelDecoder<T> model,
    required int offset,
    required int limit,
  }) => page(
    method: 'GET',
    path: '/api/collection/$type/collections/items',
    listKey: type == 'videos' ? 'video_list' : 'blog_list',
    model: model,
    query: {
      'uid': userId,
      'collection': collection,
      'offset': offset,
      'num': limit,
    },
  );

  /// Reads the collection assigned to [contentId], including its items.
  ///
  /// Use `videos` or `blogs` for [type].
  Future<ApiResponse<CollectionDetail>> itemCollection({
    required String type,
    required String contentId,
  }) {
    _checkType(type);
    return call(
      method: 'GET',
      path:
          '/api/collection/$type/${Uri.encodeComponent(contentId)}/collection',
      query: tokenQuery(null),
      decode: (value) => CollectionDetail(
        asJsonObject(value),
        type: type,
        parsingMode: client.options.jsonParsingMode,
      ),
    );
  }

  /// Sets the collection assignment for [contentId] using [fields].
  ///
  /// Use `videos` or `blogs` for [type].
  Future<ApiResponse<ApiObject>> setItemCollection({
    required String type,
    required String contentId,
    required JsonObject fields,
  }) {
    _checkType(type);
    return object(
      method: 'POST',
      path:
          '/api/collection/$type/${Uri.encodeComponent(contentId)}/collection',
      model: ApiObject.new,
      body: tokenBody(fields),
    );
  }

  /// Updates [contentId]'s collection ordering using [fields].
  ///
  /// Use `videos` or `blogs` for [type].
  Future<ApiResponse<ApiObject>> setSortOrder({
    required String type,
    required String contentId,
    required JsonObject fields,
  }) {
    _checkType(type);
    return object(
      method: 'PUT',
      path:
          '/api/collection/$type/${Uri.encodeComponent(contentId)}/collection-sort-order',
      model: ApiObject.new,
      body: tokenBody(fields),
    );
  }

  static void _checkType(String type) {
    if (type != 'videos' && type != 'blogs') {
      throw ArgumentError.value(type, 'type', 'Use videos or blogs.');
    }
  }
}
