part of '../client.dart';

/// Authentication, user lookup, and profile endpoints.
class AuthService extends _ApiService {
  /// Creates the account API for [client]. See [OttohubClient.auth].
  AuthService(super.client);

  /// Creates an infinite-loading pager for user search results.
  ApiPager<User> searchUsersPager({
    required String searchTerm,
    int pageSize = 20,
    int preloadThreshold = 0,
    void Function()? onChanged,
    ApiItemKey<User>? itemKey,
  }) {
    OttohubCancellationToken? activeRequest;
    return ApiPager<User>(
      pageSize: pageSize,
      preloadThreshold: preloadThreshold,
      onChanged: onChanged,
      cancelInFlight: () => activeRequest?.cancel(),
      itemKey: itemKey ?? (user) => user.id,
      loader: ({required offset, required limit}) {
        final cancellationToken = OttohubCancellationToken();
        activeRequest = cancellationToken;
        return searchUsers(
          searchTerm: searchTerm,
          offset: offset,
          limit: limit,
          cancellationToken: cancellationToken,
        ).then((r) => r.data);
      },
    );
  }

  /// Logs in and stores the returned token in this client.
  Future<ApiResponse<LoginResult>> login({
    required String uidOrEmail,
    required String password,
  }) => loginWithPassword(uidOrEmail: uidOrEmail, password: password);

  /// Logs in with a UID or email and password, storing the token in memory.
  Future<ApiResponse<LoginResult>> loginWithPassword({
    required String uidOrEmail,
    required String password,
  }) async {
    final result = await object<LoginResult>(
      method: 'POST',
      path: '/api/auth/login',
      model: LoginResult.new,
      body: {'uid_email': uidOrEmail, 'pw': password},
    );
    client.token = result.data.token;
    return result;
  }

  /// Registers an account using the observed registration fields.
  Future<ApiResponse<ApiObject>> register(JsonObject fields) => object(
    method: 'POST',
    path: '/api/auth/register',
    model: ApiObject.new,
    body: fields,
  );

  /// Requests an email verification code for registration.
  Future<ApiResponse<ApiObject>> requestRegistrationCode(String email) =>
      object(
        method: 'POST',
        path: '/api/auth/register/verification-code',
        model: ApiObject.new,
        body: {'email': email},
      );

  /// Submits a password reset request.
  Future<ApiResponse<ApiObject>> resetPassword(JsonObject fields) => object(
    method: 'POST',
    path: '/api/auth/password-reset',
    model: ApiObject.new,
    body: fields,
  );

  /// Requests an email verification code for password reset.
  Future<ApiResponse<ApiObject>> requestPasswordResetCode(String email) =>
      object(
        method: 'POST',
        path: '/api/auth/password-reset/verification-code',
        model: ApiObject.new,
        body: {'email': email},
      );

  /// Sends the current main-site token to the sign-in endpoint.
  Future<ApiResponse<ApiObject>> signIn() => object(
    method: 'POST',
    path: '/api/auth/sign-in',
    model: ApiObject.new,
    body: tokenBody(),
  );

  /// Reads the current account profile.
  Future<ApiResponse<Profile>> getProfile() => object(
    method: 'GET',
    path: '/api/profile',
    model: Profile.new,
    query: tokenQuery(null),
  );

  /// Validates the main-site token already assigned to this client.
  ///
  /// Applications can inject a saved token through [OttohubClient.token] and
  /// call this method to restore the account profile. A rejected HTTP 401
  /// clears the in-memory token. Other failures preserve it for retry.
  Future<ApiResponse<Profile>> restoreSession() async {
    final sessionToken = client.token;
    if (sessionToken == null || sessionToken.trim().isEmpty) {
      throw StateError('Set a main-site token before restoring the session.');
    }
    final sessionGeneration = client._tokenGeneration;
    client._invalidateResponseCache();
    try {
      return await getProfile();
    } on OttohubApiException catch (error) {
      if (error.statusCode == 401 &&
          client._tokenGeneration == sessionGeneration) {
        client.token = null;
      }
      rethrow;
    }
  }

  /// Updates the current account's profile with the fields supplied in [request].
  Future<ApiResponse<Profile>> updateProfile(ProfileUpdateRequest request) =>
      object(
        method: 'PATCH',
        path: '/api/profile',
        model: Profile.new,
        body: tokenBody(request.toJson()),
      );

  /// Reads the caller's audit/reviewer status.
  Future<ApiResponse<ApiObject>> getAuditStatus() => object(
    method: 'GET',
    path: '/api/profile/is-audit',
    model: ApiObject.new,
    query: tokenQuery(null),
  );

  /// Reads a public user profile by ID.
  Future<ApiResponse<User>> getUser(String userId) => object(
    method: 'GET',
    path: '/api/user/${Uri.encodeComponent(userId)}',
    model: User.new,
  );

  /// Searches users.
  Future<ApiResponse<ApiPage<User>>> searchUsers({
    required String searchTerm,
    int offset = 0,
    int limit = 20,
    OttohubCancellationToken? cancellationToken,
  }) => page(
    method: 'GET',
    path: '/api/user/search',
    listKey: 'user_list',
    model: User.new,
    query: {'search_term': searchTerm, 'offset': offset, 'num': limit},
    cancellationToken: cancellationToken,
  );

  /// Suggests usernames matching [match].
  Future<ApiResponse<ApiPage<User>>> matchUsernames({
    required String match,
    int limit = 10,
  }) => page(
    method: 'GET',
    path: '/api/user/username-match',
    listKey: 'user_list',
    model: User.new,
    query: {'match': match, 'num': limit},
  );

  /// Uploads or selects an avatar resource using the observed profile API.
  Future<ApiResponse<ApiObject>> updateAvatar(JsonObject fields) => object(
    method: 'POST',
    path: '/api/profile/avatar',
    model: ApiObject.new,
    body: tokenBody(fields),
  );

  /// Updates the horizontal profile cover.
  Future<ApiResponse<ApiObject>> updateHorizontalCover(JsonObject fields) =>
      object(
        method: 'POST',
        path: '/api/profile/cover-h',
        model: ApiObject.new,
        body: tokenBody(fields),
      );

  /// Updates the vertical profile cover.
  Future<ApiResponse<ApiObject>> updateVerticalCover(JsonObject fields) =>
      object(
        method: 'POST',
        path: '/api/profile/cover-v',
        model: ApiObject.new,
        body: tokenBody(fields),
      );
}
