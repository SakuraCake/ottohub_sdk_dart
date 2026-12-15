part of '../client.dart';

/// Download-center metadata and public site configuration.
class SystemService extends _ApiService {
  SystemService(super.client);

  Future<ApiResponse<ApiObject>> legalDocuments() => object(
    method: 'GET',
    path: '/api/system/legal-documents',
    model: ApiObject.new,
  );

  Future<ApiResponse<ApiPage<ApiObject>>> activeSlides() => page(
    method: 'GET',
    path: '/api/slideshow/active',
    listKey: 'slides',
    model: ApiObject.new,
  );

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

  Future<ApiResponse<ApiObject>> createSlide(JsonObject fields) => object(
    method: 'POST',
    path: '/api/slideshow',
    model: ApiObject.new,
    body: tokenBody(fields),
  );

  Future<ApiResponse<ApiObject>> updateSlide(String id, JsonObject fields) =>
      object(
        method: 'PUT',
        path: '/api/slideshow/${Uri.encodeComponent(id)}',
        model: ApiObject.new,
        body: tokenBody(fields),
      );

  Future<ApiResponse<ApiObject>> deleteSlide(String id) => object(
    method: 'DELETE',
    path: '/api/slideshow/${Uri.encodeComponent(id)}',
    model: ApiObject.new,
    body: tokenBody(),
  );

  Future<ApiResponse<ApiObject>> reorderSlides(List<JsonObject> items) =>
      object(
        method: 'PUT',
        path: '/api/slideshow/reorder',
        model: ApiObject.new,
        body: tokenBody({'items': items}),
      );

  Future<ApiResponse<LaunchScreen>> launchScreen() => object(
    method: 'GET',
    path: '/api/system/launch-screen',
    model: LaunchScreen.new,
  );

  Future<ApiResponse<DownloadMetadata>> downloadMetadata() => object(
    method: 'GET',
    path: '/api/data',
    host: ApiHost.download,
    model: DownloadMetadata.new,
  );
}
