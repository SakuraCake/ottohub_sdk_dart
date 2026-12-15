part of '../client.dart';

/// Video and blog collection endpoints.
class CollectionService extends _ApiService {
  CollectionService(super.client);

  Future<ApiResponse<ApiPage<ApiObject>>> collections({
    required String type,
    required String userId,
  }) {
    _checkType(type);
    return page(
      method: 'GET',
      path: '/api/collection/$type/collections',
      listKey: 'collection_list',
      model: ApiObject.new,
      query: {'uid': userId},
    );
  }

  Future<ApiResponse<ApiPage<ApiObject>>> items({
    required String type,
    required String userId,
    required String collection,
    int offset = 0,
    int limit = 20,
  }) {
    _checkType(type);
    return page(
      method: 'GET',
      path: '/api/collection/$type/collections/items',
      listKey: type == 'videos' ? 'video_list' : 'blog_list',
      model: ApiObject.new,
      query: {
        'uid': userId,
        'collection': collection,
        'offset': offset,
        'num': limit,
      },
    );
  }

  Future<ApiResponse<ApiObject>> itemCollection({
    required String type,
    required String contentId,
  }) {
    _checkType(type);
    return object(
      method: 'GET',
      path:
          '/api/collection/$type/${Uri.encodeComponent(contentId)}/collection',
      model: ApiObject.new,
      query: tokenQuery(null),
    );
  }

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
