part of '../client.dart';

/// Public media search and authenticated media-library operations.
class MediaService extends _ApiService {
  MediaService(super.client);

  Future<ApiResponse<ApiPage<Media>>> search({
    String? searchTerm,
    int offset = 0,
    int limit = 20,
    JsonObject filters = const {},
  }) => page(
    method: 'GET',
    path: '/api/media/search',
    listKey: 'media_list',
    model: Media.new,
    query: {
      'search_term': searchTerm,
      'offset': offset,
      'num': limit,
      ...filters,
    },
  );

  Future<ApiResponse<ApiPage<Media>>> latest({
    int offset = 0,
    int limit = 20,
  }) => page(
    method: 'GET',
    path: '/api/media/new',
    listKey: 'media_list',
    model: Media.new,
    query: {'offset': offset, 'num': limit},
  );

  Future<ApiResponse<ApiPage<Media>>> random({int limit = 20}) => page(
    method: 'GET',
    path: '/api/media/random',
    listKey: 'media_list',
    model: Media.new,
    query: {'num': limit},
  );

  Future<ApiResponse<ApiPage<Media>>> manage({
    int offset = 0,
    int limit = 20,
    JsonObject filters = const {},
  }) => page(
    method: 'POST',
    path: '/api/media/manage',
    listKey: 'media_list',
    model: Media.new,
    body: tokenBody({'offset': offset, 'num': limit, ...filters}),
  );

  Future<ApiResponse<Media>> detail(String mediaId) => call(
    method: 'GET',
    path: '/api/media/${Uri.encodeComponent(mediaId)}',
    query: tokenQuery(null),
    decode: (value) {
      final data = asJsonObject(value);
      final items = data['media_list'];
      if (items is List && items.isNotEmpty && items.first is Map) {
        return Media(asJsonObject(items.first));
      }
      throw FormatException('Expected media_list to contain a media record.');
    },
  );

  Future<ApiResponse<ApiObject>> delete(String mediaId) => object(
    method: 'DELETE',
    path: '/api/media/${Uri.encodeComponent(mediaId)}',
    model: ApiObject.new,
    body: tokenBody(),
  );

  Future<ApiResponse<ApiObject>> favorite(String mediaId) => object(
    method: 'POST',
    path: '/api/media/${Uri.encodeComponent(mediaId)}/favorite',
    model: ApiObject.new,
    body: tokenBody(),
  );

  Future<ApiResponse<ApiObject>> report({
    required String mediaId,
    required String reason,
  }) => object(
    method: 'POST',
    path: '/api/media/${Uri.encodeComponent(mediaId)}/report',
    model: ApiObject.new,
    body: tokenBody({'reason': reason}),
  );

  Future<ApiResponse<ApiObject>> update(String mediaId, JsonObject fields) =>
      object(
        method: 'POST',
        path: '/api/media/${Uri.encodeComponent(mediaId)}/update',
        model: ApiObject.new,
        body: tokenBody(fields),
      );

  Future<ApiResponse<ApiObject>> appeal(String mediaId, {String? reason}) =>
      object(
        method: 'POST',
        path: '/api/media/${Uri.encodeComponent(mediaId)}/appeal',
        model: ApiObject.new,
        body: tokenBody({'reason': reason}),
      );

  Future<ApiResponse<ApiPage<Media>>> audit({int offset = 0, int limit = 20}) =>
      page(
        method: 'GET',
        path: '/api/media/audit',
        listKey: 'media_list',
        model: Media.new,
        query: tokenQuery({'offset': offset, 'num': limit}),
      );

  Future<ApiResponse<ApiObject>> auditDecision(
    String mediaId, {
    required bool approve,
    String? reason,
  }) => object(
    method: 'POST',
    path:
        '/api/media/${Uri.encodeComponent(mediaId)}/${approve ? 'approve' : 'reject'}',
    model: ApiObject.new,
    body: tokenBody({'reason': reason}),
  );

  Future<ApiResponse<MediaDirectoryListing>> directoryList({
    required String type,
    String objectKey = '',
  }) => object(
    method: 'POST',
    path: '/api/media/directory_list',
    model: MediaDirectoryListing.new,
    body: tokenBody({'type': type, 'object_key': objectKey}),
  );

  Future<ApiResponse<ApiObject>> setObjectKey({
    required String mediaId,
    required String type,
    required String objectKey,
  }) => object(
    method: 'POST',
    path: '/api/media/${Uri.encodeComponent(mediaId)}/set_object_key',
    model: ApiObject.new,
    body: tokenBody({'type': type, 'object_key': objectKey}),
  );
}
