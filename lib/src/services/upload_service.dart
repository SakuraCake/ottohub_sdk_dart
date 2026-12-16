part of '../client.dart';

/// Presigned upload endpoints and direct-to-storage transfers.
class UploadService extends _ApiService {
  UploadService(super.client);

  Future<ApiResponse<PresignedUpload>> requestVideoUpload({
    required String extension,
  }) => object(
    method: 'GET',
    path: '/api/video/video-presigned',
    model: PresignedUpload.new,
    query: tokenQuery({'extension': extension}),
  );

  Future<ApiResponse<MultipartPresignedUpload>> requestMultipartVideoUpload({
    required String extension,
    required int partCount,
  }) => object(
    method: 'GET',
    path: '/api/video/video-presigned-multipart',
    model: MultipartPresignedUpload.new,
    query: tokenQuery({'extension': extension, 'part_count': partCount}),
  );

  Future<ApiResponse<PresignedUpload>> requestVideoCoverUpload({
    required String extension,
  }) => object(
    method: 'GET',
    path: '/api/video/cover-presigned',
    model: PresignedUpload.new,
    query: tokenQuery({'extension': extension}),
  );

  Future<ApiResponse<PresignedUpload>> requestVideoUpdateCoverUpload({
    required String videoId,
    required String extension,
  }) => object(
    method: 'GET',
    path: '/api/video/update-cover-presigned',
    model: PresignedUpload.new,
    query: tokenQuery({'vid': videoId, 'extension': extension}),
  );

  Future<ApiResponse<PresignedUpload>> requestVideoReplacementUpload({
    required String videoId,
    required String extension,
  }) => object(
    method: 'GET',
    path: '/api/video/update-video-presigned',
    model: PresignedUpload.new,
    query: tokenQuery({'vid': videoId, 'extension': extension}),
  );

  Future<ApiResponse<MultipartPresignedUpload>>
  requestMultipartVideoReplacementUpload({
    required String videoId,
    required String extension,
    required int partCount,
  }) => object(
    method: 'GET',
    path: '/api/video/update-video-presigned-multipart',
    model: MultipartPresignedUpload.new,
    query: tokenQuery({
      'vid': videoId,
      'extension': extension,
      'part_count': partCount,
    }),
  );

  Future<ApiResponse<PresignedUpload>> requestMediaUpload({
    required String extension,
  }) => object(
    method: 'GET',
    path: '/api/media/presigned',
    model: PresignedUpload.new,
    query: tokenQuery({'extension': extension}),
  );

  Future<ApiResponse<MultipartPresignedUpload>> requestMultipartMediaUpload({
    required String extension,
    required int partCount,
  }) => object(
    method: 'GET',
    path: '/api/media/presigned_multipart',
    model: MultipartPresignedUpload.new,
    query: tokenQuery({'extension': extension, 'part_count': partCount}),
  );

  Future<ApiResponse<PresignedUpload>> requestMediaCoverUpload({
    required String extension,
  }) => object(
    method: 'GET',
    path: '/api/media/cover-presigned',
    model: PresignedUpload.new,
    query: tokenQuery({'extension': extension}),
  );

  Future<ApiResponse<PresignedUpload>> requestMediaReplacementUpload({
    required String mediaId,
    required String extension,
  }) => object(
    method: 'GET',
    path: '/api/media/replace-presigned',
    model: PresignedUpload.new,
    query: tokenQuery({'media_id': mediaId, 'extension': extension}),
  );

  Future<ApiResponse<MultipartPresignedUpload>>
  requestMultipartMediaReplacementUpload({
    required String mediaId,
    required String extension,
    required int partCount,
  }) => object(
    method: 'GET',
    path: '/api/media/replace-presigned-multipart',
    model: MultipartPresignedUpload.new,
    query: tokenQuery({
      'media_id': mediaId,
      'extension': extension,
      'part_count': partCount,
    }),
  );

  Future<ApiResponse<PresignedUpload>> requestMediaUpdateCoverUpload({
    required String mediaId,
    required String extension,
  }) => object(
    method: 'GET',
    path: '/api/media/update-cover-presigned',
    model: PresignedUpload.new,
    query: tokenQuery({'media_id': mediaId, 'extension': extension}),
  );

  Future<ApiResponse<ApiObject>> requestImageUpload(JsonObject fields) =>
      object(
        method: 'POST',
        path: '/api/image/upload',
        model: ApiObject.new,
        body: tokenBody(fields),
      );

  /// Streams bytes to a storage URL returned by a presigned endpoint.
  Future<void> putPresigned({
    required Uri uri,
    required Stream<List<int>> bytes,
    required int contentLength,
    required String contentType,
    Map<String, String> headers = const {},
    OttohubCancellationToken? cancellationToken,
  }) async {
    await client._upload(
      uri: uri,
      bytes: bytes,
      contentLength: contentLength,
      contentType: contentType,
      headers: headers,
      cancellationToken: cancellationToken,
    );
  }

  /// Uploads an in-memory byte buffer to a presigned storage URL.
  Future<void> putPresignedBytes({
    required Uri uri,
    required List<int> bytes,
    required String contentType,
    Map<String, String> headers = const {},
    OttohubCancellationToken? cancellationToken,
  }) => putPresigned(
    uri: uri,
    bytes: Stream<List<int>>.value(bytes),
    contentLength: bytes.length,
    contentType: contentType,
    headers: headers,
    cancellationToken: cancellationToken,
  );

  Future<ApiResponse<ApiObject>> completeVideoMultipart(JsonObject fields) =>
      object(
        method: 'POST',
        path: '/api/video/multipart-complete',
        model: ApiObject.new,
        body: tokenBody(fields),
      );

  Future<ApiResponse<ApiObject>> completeMediaMultipart(JsonObject fields) =>
      object(
        method: 'POST',
        path: '/api/media/multipart_complete',
        model: ApiObject.new,
        body: tokenBody(fields),
      );

  Future<ApiResponse<ApiObject>> submitMedia(JsonObject fields) => object(
    method: 'POST',
    path: '/api/media/upload',
    model: ApiObject.new,
    body: tokenBody(fields),
  );

  Future<ApiResponse<ApiObject>> replaceMediaSource({
    required String mediaId,
    required String mediaUrl,
    required int fileSize,
  }) => object(
    method: 'POST',
    path: '/api/media/${Uri.encodeComponent(mediaId)}/replace-source',
    model: ApiObject.new,
    body: tokenBody({'media_url': mediaUrl, 'file_size': fileSize}),
  );

  Future<ApiResponse<ApiObject>> updateVideoStorage({
    required String videoId,
    required JsonObject fields,
  }) => object(
    method: 'POST',
    path: '/api/video/update-r2/${Uri.encodeComponent(videoId)}',
    model: ApiObject.new,
    body: tokenBody(fields),
  );
}
