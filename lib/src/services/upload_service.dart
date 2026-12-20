part of '../client.dart';

/// Presigned upload endpoints and direct-to-storage transfers.
class UploadService extends _ApiService {
  /// Creates the upload API for [client]. See [OttohubClient.uploads].
  UploadService(super.client);

  /// Requests a signed storage URL for a new video file.
  ///
  /// Transfer the file to the returned URL with [putPresigned] or
  /// [putPresignedBytes].
  Future<ApiResponse<PresignedUpload>> requestVideoUpload({
    required String extension,
  }) => object(
    method: 'GET',
    path: '/api/video/video-presigned',
    model: PresignedUpload.new,
    query: tokenQuery({'extension': extension}),
  );

  /// Requests [partCount] signed URLs for a new multipart video upload.
  Future<ApiResponse<MultipartPresignedUpload>> requestMultipartVideoUpload({
    required String extension,
    required int partCount,
  }) => object(
    method: 'GET',
    path: '/api/video/video-presigned-multipart',
    model: MultipartPresignedUpload.new,
    query: tokenQuery({'extension': extension, 'part_count': partCount}),
  );

  /// Requests a signed URL for a new video's cover image.
  Future<ApiResponse<PresignedUpload>> requestVideoCoverUpload({
    required String extension,
  }) => object(
    method: 'GET',
    path: '/api/video/cover-presigned',
    model: PresignedUpload.new,
    query: tokenQuery({'extension': extension}),
  );

  /// Requests a signed URL for replacing [videoId]'s cover image.
  Future<ApiResponse<PresignedUpload>> requestVideoUpdateCoverUpload({
    required String videoId,
    required String extension,
  }) => object(
    method: 'GET',
    path: '/api/video/update-cover-presigned',
    model: PresignedUpload.new,
    query: tokenQuery({'vid': videoId, 'extension': extension}),
  );

  /// Requests a signed URL for replacing the file of an existing [videoId].
  Future<ApiResponse<PresignedUpload>> requestVideoReplacementUpload({
    required String videoId,
    required String extension,
  }) => object(
    method: 'GET',
    path: '/api/video/update-video-presigned',
    model: PresignedUpload.new,
    query: tokenQuery({'vid': videoId, 'extension': extension}),
  );

  /// Requests signed part URLs for replacing the file of [videoId].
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

  /// Requests a signed URL for a new media-library file.
  Future<ApiResponse<PresignedUpload>> requestMediaUpload({
    required String extension,
  }) => object(
    method: 'GET',
    path: '/api/media/presigned',
    model: PresignedUpload.new,
    query: tokenQuery({'extension': extension}),
  );

  /// Requests [partCount] signed URLs for a new multipart media upload.
  Future<ApiResponse<MultipartPresignedUpload>> requestMultipartMediaUpload({
    required String extension,
    required int partCount,
  }) => object(
    method: 'GET',
    path: '/api/media/presigned_multipart',
    model: MultipartPresignedUpload.new,
    query: tokenQuery({'extension': extension, 'part_count': partCount}),
  );

  /// Requests a signed URL for a new media-library cover.
  Future<ApiResponse<PresignedUpload>> requestMediaCoverUpload({
    required String extension,
  }) => object(
    method: 'GET',
    path: '/api/media/cover-presigned',
    model: PresignedUpload.new,
    query: tokenQuery({'extension': extension}),
  );

  /// Requests a signed URL for replacing the file of [mediaId].
  Future<ApiResponse<PresignedUpload>> requestMediaReplacementUpload({
    required String mediaId,
    required String extension,
  }) => object(
    method: 'GET',
    path: '/api/media/replace-presigned',
    model: PresignedUpload.new,
    query: tokenQuery({'media_id': mediaId, 'extension': extension}),
  );

  /// Requests signed part URLs for replacing the file of [mediaId].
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

  /// Requests a signed URL for replacing [mediaId]'s cover.
  Future<ApiResponse<PresignedUpload>> requestMediaUpdateCoverUpload({
    required String mediaId,
    required String extension,
  }) => object(
    method: 'GET',
    path: '/api/media/update-cover-presigned',
    model: PresignedUpload.new,
    query: tokenQuery({'media_id': mediaId, 'extension': extension}),
  );

  /// Uploads an inline image using a generated filename.
  ///
  /// Requires a signed-in main-site account and the exact, positive
  /// [contentLength] in bytes. [contentType] must be `image/jpeg`, `image/png`,
  /// `image/gif`, or `image/webp`. The result's [ApiObject.json] contains the
  /// endpoint's response fields, including `image_url` when supplied.
  ///
  /// The transfer uses [OttohubOptions.uploadTimeout] and consumes [bytes]
  /// once. To try again after failure, supply a fresh stream.
  Future<ApiResponse<ApiObject>> uploadImage({
    required Stream<List<int>> bytes,
    required int contentLength,
    required String contentType,
    OttohubCancellationToken? cancellationToken,
  }) {
    if (contentLength <= 0) {
      throw ArgumentError.value(contentLength, 'contentLength');
    }
    final extension = switch (contentType) {
      'image/jpeg' => 'jpg',
      'image/png' => 'png',
      'image/webp' => 'webp',
      'image/gif' => 'gif',
      _ => throw ArgumentError.value(contentType, 'contentType'),
    };
    return _imageRequest(
      http.MultipartFile(
        'file_img',
        bytes,
        contentLength,
        filename: 'image.$extension',
        contentType: http.MediaType.parse(contentType),
      ),
      cancellationToken,
    );
  }

  /// Preserves legacy JSON requests and accepts a multipart file in file_img.
  @Deprecated('Use uploadImage for multipart image uploads.')
  Future<ApiResponse<ApiObject>> requestImageUpload(JsonObject fields) {
    final file = fields['file_img'];
    if (file is! http.MultipartFile) {
      return object(
        method: 'POST',
        path: '/api/image/upload',
        model: ApiObject.new,
        body: tokenBody(fields),
      );
    }
    if (file.field != 'file_img') {
      throw ArgumentError('Expected the multipart field file_img.');
    }
    return _imageRequest(file, null);
  }

  Future<ApiResponse<ApiObject>> _imageRequest(
    http.MultipartFile image,
    OttohubCancellationToken? cancellationToken,
  ) {
    final token = client.token;
    if (token == null || token.trim().isEmpty) {
      throw StateError('Login required.');
    }
    return client._request(
      method: 'POST',
      path: '/api/image/upload',
      body: (token: token, image: image),
      cancellationToken: cancellationToken,
      decode: (value) => ApiObject(
        asJsonObject(value),
        parsingMode: client.options.jsonParsingMode,
      ),
    );
  }

  /// Streams bytes to a storage URL returned by a presigned endpoint.
  ///
  /// Supply the exact byte count in [contentLength] and any [headers] required
  /// by the signed URL. The transfer uses [OttohubOptions.uploadTimeout].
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
  ///
  /// This is [putPresigned] with the content length taken from [bytes].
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

  /// Finalizes a multipart video upload after all parts have been transferred.
  Future<ApiResponse<ApiObject>> completeVideoMultipart(JsonObject fields) =>
      object(
        method: 'POST',
        path: '/api/video/multipart-complete',
        model: ApiObject.new,
        body: tokenBody(fields),
      );

  /// Finalizes a multipart media upload after all parts have been transferred.
  Future<ApiResponse<ApiObject>> completeMediaMultipart(JsonObject fields) =>
      object(
        method: 'POST',
        path: '/api/media/multipart_complete',
        model: ApiObject.new,
        body: tokenBody(fields),
      );

  /// Creates a media-library record with the uploaded object and metadata in
  /// [fields].
  Future<ApiResponse<ApiObject>> submitMedia(JsonObject fields) => object(
    method: 'POST',
    path: '/api/media/upload',
    model: ApiObject.new,
    body: tokenBody(fields),
  );

  /// Updates [mediaId] to point to the uploaded [mediaUrl] of [fileSize] bytes.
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

  /// Updates the storage metadata of [videoId] using [fields].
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
