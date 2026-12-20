part of '../client.dart';

/// Public media search and authenticated media-library operations.
class MediaService extends _ApiService {
  /// Creates the media-library API for [client]. See [OttohubClient.media].
  MediaService(super.client);

  /// Searches public media records using optional [searchTerm] and [filters].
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

  /// Lists recent entries in the public media library.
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

  /// Requests up to [limit] random media-library records.
  Future<ApiResponse<ApiPage<Media>>> random({int limit = 20}) => page(
    method: 'GET',
    path: '/api/media/random',
    listKey: 'media_list',
    model: Media.new,
    query: {'num': limit},
  );

  /// Lists records in the current account's media management view.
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

  /// Reads the media record identified by [mediaId].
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

  /// Deletes the media entry identified by [mediaId].
  Future<ApiResponse<ApiObject>> delete(String mediaId) => object(
    method: 'DELETE',
    path: '/api/media/${Uri.encodeComponent(mediaId)}',
    model: ApiObject.new,
    body: tokenBody(),
  );

  /// Sends a favorite action for [mediaId] as the current account.
  Future<ApiResponse<ApiObject>> favorite(String mediaId) => object(
    method: 'POST',
    path: '/api/media/${Uri.encodeComponent(mediaId)}/favorite',
    model: ApiObject.new,
    body: tokenBody(),
  );

  /// Reports [mediaId] with the supplied [reason].
  Future<ApiResponse<ApiObject>> report({
    required String mediaId,
    required String reason,
  }) => object(
    method: 'POST',
    path: '/api/media/${Uri.encodeComponent(mediaId)}/report',
    model: ApiObject.new,
    body: tokenBody({'reason': reason}),
  );

  /// Updates the metadata of [mediaId] using [request].
  Future<ApiResponse<Media>> update(
    String mediaId,
    MediaUpdateRequest request,
  ) => object(
    method: 'POST',
    path: '/api/media/${Uri.encodeComponent(mediaId)}/update',
    model: Media.new,
    body: tokenBody(request.toJson()),
  );

  /// Appeals a moderation decision for [mediaId].
  Future<ApiResponse<ApiObject>> appeal(String mediaId, {String? reason}) =>
      object(
        method: 'POST',
        path: '/api/media/${Uri.encodeComponent(mediaId)}/appeal',
        model: ApiObject.new,
        body: tokenBody({'reason': reason}),
      );

  /// Lists media records awaiting review.
  Future<ApiResponse<ApiPage<Media>>> audit({int offset = 0, int limit = 20}) =>
      page(
        method: 'GET',
        path: '/api/media/audit',
        listKey: 'media_list',
        model: Media.new,
        query: tokenQuery({'offset': offset, 'num': limit}),
      );

  /// Approves or rejects [mediaId] in the review queue.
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

  /// Lists media directories and files for [type], such as `favorite`.
  ///
  /// An empty [objectKey] requests the root directory.
  Future<ApiResponse<MediaDirectoryListing>> directoryList({
    required String type,
    String objectKey = '',
  }) => object(
    method: 'POST',
    path: '/api/media/directory_list',
    model: MediaDirectoryListing.new,
    body: tokenBody({'type': type, 'object_key': objectKey}),
  );

  /// Updates the favorites directory key for [mediaId] and [type].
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
