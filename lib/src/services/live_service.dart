part of '../client.dart';

/// APIs for the OTTOhub live site at `otoo.live`.
///
/// This service keeps its authentication token separate from the main-site
/// token. The live site currently authenticates requests with a Bearer token.
class LiveService extends _ApiService {
  LiveService(super.client);

  /// Logs in with a UID or email and stores the returned token in memory.
  Future<ApiResponse<LiveLoginResult>> login({
    required String uidOrEmail,
    required String password,
  }) async {
    final response = await object<LiveLoginResult>(
      method: 'POST',
      path: '/api/auth/login',
      host: ApiHost.live,
      model: LiveLoginResult.new,
      body: {'uid_email': uidOrEmail, 'pw': password},
    );
    client.liveToken = response.data.token;
    return response;
  }

  /// Reads the authenticated user's account, room, and live state.
  Future<ApiResponse<LiveAccountState>> currentAccount() => object(
    method: 'GET',
    path: '/api/auth/me',
    host: ApiHost.live,
    headers: _authorizationHeaders,
    model: LiveAccountState.new,
  );

  /// Reads the currently listed live rooms.
  ///
  /// The observed endpoint returns a flat list without pagination metadata.
  Future<ApiResponse<List<LiveStream>>> list() => call(
    method: 'GET',
    path: '/api/live/list',
    host: ApiHost.live,
    decode: (value) {
      final mode = client.options.jsonParsingMode;
      final response = value is Map ? asJsonObject(value) : <String, Object?>{};
      final rawList = response['list'];
      if (mode == JsonParsingMode.strict && rawList is! List) {
        throw FormatException('Expected "list" to be a list.');
      }
      if (mode == JsonParsingMode.strict &&
          (rawList as List).any((item) => item is! Map)) {
        throw FormatException('Expected every live-list item to be an object.');
      }
      return rawList is List
          ? rawList
                .whereType<Map>()
                .map(
                  (item) => LiveStream(asJsonObject(item), parsingMode: mode),
                )
                .toList(growable: false)
          : <LiveStream>[];
    },
  );

  /// Reads the available playback lines.
  Future<ApiResponse<List<LivePlayLine>>> playLines() => call(
    method: 'GET',
    path: '/api/live/play-lines',
    host: ApiHost.live,
    decode: (value) {
      final mode = client.options.jsonParsingMode;
      final response = value is Map ? asJsonObject(value) : <String, Object?>{};
      final rawLines = response['lines'];
      if (mode == JsonParsingMode.strict && rawLines is! List) {
        throw FormatException('Expected "lines" to be a list.');
      }
      if (mode == JsonParsingMode.strict &&
          (rawLines as List).any((item) => item is! Map)) {
        throw FormatException('Expected every playback line to be an object.');
      }
      return rawLines is List
          ? rawLines
                .whereType<Map>()
                .map(
                  (item) => LivePlayLine(asJsonObject(item), parsingMode: mode),
                )
                .toList(growable: false)
          : <LivePlayLine>[];
    },
  );

  /// Reads public live-site settings and its announcement text.
  Future<ApiResponse<LiveSiteSettings>> siteSettings() => object(
    method: 'GET',
    path: '/api/site/settings',
    host: ApiHost.live,
    model: LiveSiteSettings.new,
  );

  Map<String, String> get _authorizationHeaders => {
    if (client.liveToken != null) 'Authorization': 'Bearer ${client.liveToken}',
  };
}
