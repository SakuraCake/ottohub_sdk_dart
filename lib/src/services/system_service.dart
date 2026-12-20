part of '../client.dart';

/// Download-center metadata and public site configuration.
class SystemService extends _ApiService {
  /// Creates the system API for [client]. See [OttohubClient.system].
  SystemService(super.client);

  /// Reads the site's published legal-document metadata.
  Future<ApiResponse<ApiObject>> legalDocuments() => object(
    method: 'GET',
    path: '/api/system/legal-documents',
    model: ApiObject.new,
  );

  /// Lists currently active slideshow entries.
  Future<ApiResponse<ApiPage<ApiObject>>> activeSlides() => page(
    method: 'GET',
    path: '/api/slideshow/active',
    listKey: 'slides',
    model: ApiObject.new,
  );

  /// Lists slideshow entries for management using offset pagination.
  Future<ApiResponse<ApiPage<ApiObject>>> slides({
    String? sortBy,
    String? order,
  }) => page(
    method: 'GET',
    path: '/api/slideshow',
    listKey: 'slides',
    model: ApiObject.new,
    query: tokenQuery({'sort_by': sortBy, 'order': order}),
  );

  /// Creates a slideshow entry using [fields].
  Future<ApiResponse<ApiObject>> createSlide(JsonObject fields) => object(
    method: 'POST',
    path: '/api/slideshow',
    model: ApiObject.new,
    body: tokenBody(fields),
  );

  /// Updates the slideshow entry identified by [id].
  Future<ApiResponse<ApiObject>> updateSlide(String id, JsonObject fields) =>
      object(
        method: 'PUT',
        path: '/api/slideshow/${Uri.encodeComponent(id)}',
        model: ApiObject.new,
        body: tokenBody(fields),
      );

  /// Deletes the slideshow entry identified by [id].
  Future<ApiResponse<ApiObject>> deleteSlide(String id) => object(
    method: 'DELETE',
    path: '/api/slideshow/${Uri.encodeComponent(id)}',
    model: ApiObject.new,
    body: tokenBody(),
  );

  /// Submits a new slideshow ordering using [items].
  Future<ApiResponse<ApiObject>> reorderSlides(List<JsonObject> items) =>
      object(
        method: 'PUT',
        path: '/api/slideshow/reorder',
        model: ApiObject.new,
        body: tokenBody({'items': items}),
      );

  /// Reads the light and dark launch-screen artwork URLs.
  Future<ApiResponse<LaunchScreen>> launchScreen() => object(
    method: 'GET',
    path: '/api/system/launch-screen',
    model: LaunchScreen.new,
  );

  /// Reads platform release metadata from the download center.
  Future<ApiResponse<DownloadMetadata>> downloadMetadata() => object(
    method: 'GET',
    path: '/api/data',
    host: ApiHost.download,
    model: DownloadMetadata.new,
  );
}
