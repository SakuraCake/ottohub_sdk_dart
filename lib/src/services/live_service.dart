part of '../client.dart';

/// APIs for the OTTOhub-recognized third-party live platform at `otoo.live`.
///
/// The platform is independently operated and uses a separate Bearer token.
/// The observed API has no confirmed exchange from a main-site token.
class OtooLiveService extends _ApiService {
  /// Creates the live-platform API for [client]. See [OttohubClient.otooLive].
  OtooLiveService(super.client);

  /// Logs in with a UID or email and password.
  ///
  /// The returned platform token is stored in [OttohubClient.liveToken]. A
  /// main-site token cannot currently be used in place of these credentials.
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

  /// Validates a previously stored live-platform token and restores the
  /// session in this client.
  ///
  /// The application remains responsible for securely persisting [token]. A
  /// rejected HTTP 401 clears the stored in-memory token. Other failures leave
  /// it available so the caller can retry after a network or server problem.
  Future<ApiResponse<LiveAccountState>> resumeSession(String token) async {
    if (token.trim().isEmpty) {
      throw ArgumentError.value(token, 'token', 'Must not be empty.');
    }
    client.liveToken = token;
    return restoreSession();
  }

  /// Validates the live-platform token already assigned to this client.
  ///
  /// This is convenient when the token was supplied to [OttohubClient] or
  /// restored by the application before creating its services. A rejected
  /// HTTP 401 clears the in-memory token. Other failures preserve it for retry.
  Future<ApiResponse<LiveAccountState>> restoreSession() async {
    final sessionToken = client.liveToken;
    if (sessionToken == null || sessionToken.isEmpty) {
      throw StateError(
        'Set a live-platform token before restoring the session.',
      );
    }
    final sessionGeneration = client._liveTokenGeneration;
    client._invalidateResponseCache();
    try {
      return await currentAccount();
    } on OttohubApiException catch (error) {
      if (error.statusCode == 401 &&
          client._liveTokenGeneration == sessionGeneration) {
        client.liveToken = null;
      }
      rethrow;
    }
  }

  /// Clears the in-memory live-platform session.
  ///
  /// This does not revoke the token on the server. The observed API did not
  /// expose a confirmed live-platform logout endpoint.
  void clearSession() => client.liveToken = null;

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

  /// Alias for [list].
  Future<ApiResponse<List<LiveStream>>> listRooms() => list();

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

/// Compatibility name for [OtooLiveService].
typedef LiveService = OtooLiveService;
