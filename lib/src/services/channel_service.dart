part of '../client.dart';

/// Channel discovery, membership, following, and management endpoints.
class ChannelService extends _ApiService {
  ChannelService(super.client);

  /// Creates a one-based page-number pager for channel discovery.
  ApiPageNumberPager<Channel> listPager({
    int pageSize = 20,
    String? sort,
    String? order,
    String? keyword,
    int preloadThreshold = 0,
    void Function()? onChanged,
    ApiItemKey<Channel>? itemKey,
  }) {
    OttohubCancellationToken? activeRequest;
    return ApiPageNumberPager<Channel>(
      pageSize: pageSize,
      preloadThreshold: preloadThreshold,
      onChanged: onChanged,
      cancelInFlight: () => activeRequest?.cancel(),
      itemKey: itemKey ?? (channel) => channel.id,
      loader: ({required page, required limit}) {
        final cancellationToken = OttohubCancellationToken();
        activeRequest = cancellationToken;
        return list(
          pageNumber: page,
          pageSize: limit,
          sort: sort,
          order: order,
          keyword: keyword,
          cancellationToken: cancellationToken,
        ).then((r) => r.data);
      },
    );
  }

  Future<ApiResponse<ApiPage<Channel>>> list({
    int pageNumber = 1,
    int pageSize = 20,
    String? sort,
    String? order,
    String? keyword,
    OttohubCancellationToken? cancellationToken,
  }) => page(
    method: 'GET',
    path: '/api/channel',
    listKey: 'channels',
    model: Channel.new,
    query: {
      'page': pageNumber,
      'limit': pageSize,
      'sort': sort,
      'order': order,
      'keyword': keyword,
    },
    cancellationToken: cancellationToken,
  );

  Future<ApiResponse<ApiPage<Channel>>> search({
    required String keyword,
    String? ownerId,
    int offset = 0,
    int limit = 20,
  }) => page(
    method: 'GET',
    path: '/api/channel/search',
    listKey: 'channels',
    model: Channel.new,
    query: tokenQuery({
      'keyword': keyword,
      'owner_uid': ownerId,
      'offset': offset,
      'num': limit,
    }),
  );

  Future<ApiResponse<Channel>> detail(String channelId) => object(
    method: 'GET',
    path: '/api/channel/${Uri.encodeComponent(channelId)}',
    model: Channel.new,
    query: tokenQuery(null),
  );

  Future<ApiResponse<ApiPage<ChannelSection>>> sections(String channelId) =>
      page(
        method: 'GET',
        path: '/api/channel/${Uri.encodeComponent(channelId)}/sections',
        listKey: 'sections',
        model: ChannelSection.new,
        query: tokenQuery(null),
      );

  Future<ApiResponse<ApiPage<ChannelContent>>> content(
    String channelId, {
    int offset = 0,
    int limit = 20,
    JsonObject filters = const {},
  }) => page(
    method: 'GET',
    path: '/api/channel/${Uri.encodeComponent(channelId)}/content',
    listKey: 'content',
    model: ChannelContent.new,
    query: {'offset': offset, 'num': limit, ...filters},
  );

  Future<ApiResponse<ChannelContent>> contentItem(
    String channelId,
    String type,
    String contentId,
  ) => object(
    method: 'GET',
    path:
        '/api/channel/${Uri.encodeComponent(channelId)}/content/${Uri.encodeComponent(type)}/${Uri.encodeComponent(contentId)}',
    model: ChannelContent.new,
  );

  Future<ApiResponse<ApiPage<ChannelMember>>> members(
    String channelId, {
    int pageNumber = 1,
    int pageSize = 20,
    String? status,
    String? role,
  }) => page(
    method: 'GET',
    path: '/api/channel/${Uri.encodeComponent(channelId)}/members',
    listKey: 'members',
    model: ChannelMember.new,
    query: tokenQuery({
      'page': pageNumber,
      'limit': pageSize,
      'status': status,
      'role': role,
    }),
  );

  Future<ApiResponse<ApiPage<ChannelMember>>> pendingMembers(
    String channelId, {
    int pageNumber = 1,
    int pageSize = 20,
  }) => page(
    method: 'GET',
    path: '/api/channel/${Uri.encodeComponent(channelId)}/members/pending',
    listKey: 'members',
    model: ChannelMember.new,
    query: tokenQuery({'page': pageNumber, 'limit': pageSize}),
  );

  Future<ApiResponse<ApiObject>> membershipRequest(
    String channelId, {
    required bool join,
    JsonObject fields = const {},
  }) => object(
    method: join ? 'POST' : 'DELETE',
    path: '/api/channel/${Uri.encodeComponent(channelId)}/members',
    model: ApiObject.new,
    body: tokenBody(fields),
  );

  Future<ApiResponse<ApiObject>> leave(String channelId) => object(
    method: 'DELETE',
    path: '/api/channel/${Uri.encodeComponent(channelId)}/members/me',
    model: ApiObject.new,
    body: tokenBody(),
  );

  Future<ApiResponse<ApiObject>> decideMembership(
    String channelId,
    String userId, {
    required bool approve,
    String? reason,
    String? verificationCode,
  }) => object(
    method: approve ? 'PUT' : 'DELETE',
    path:
        '/api/channel/${Uri.encodeComponent(channelId)}/members/${Uri.encodeComponent(userId)}',
    model: ApiObject.new,
    body: tokenBody({'reason': reason, 'verification_code': verificationCode}),
  );

  Future<ApiResponse<ApiObject>> setMemberRole(
    String channelId,
    String userId,
    String role,
  ) => object(
    method: 'PUT',
    path:
        '/api/channel/${Uri.encodeComponent(channelId)}/members/${Uri.encodeComponent(userId)}/role',
    model: ApiObject.new,
    body: tokenBody({'role': role}),
  );

  Future<ApiResponse<ApiObject>> follow(String channelId) => object(
    method: 'POST',
    path: '/api/channel/${Uri.encodeComponent(channelId)}/follow',
    model: ApiObject.new,
    body: tokenBody(),
  );

  Future<ApiResponse<ApiObject>> unfollow(String channelId) => object(
    method: 'DELETE',
    path: '/api/channel/${Uri.encodeComponent(channelId)}/follow',
    model: ApiObject.new,
    body: tokenBody(),
  );

  Future<ApiResponse<ApiPage<ChannelBlacklistEntry>>> blacklist(
    String channelId, {
    int offset = 0,
    int limit = 20,
  }) => page(
    method: 'GET',
    path: '/api/channel/${Uri.encodeComponent(channelId)}/blacklist',
    listKey: 'blacklist',
    model: ChannelBlacklistEntry.new,
    query: tokenQuery({'offset': offset, 'num': limit}),
  );

  Future<ApiResponse<ApiObject>> addToBlacklist(
    String channelId,
    String userId, {
    String? reason,
  }) => object(
    method: 'POST',
    path: '/api/channel/${Uri.encodeComponent(channelId)}/blacklist',
    model: ApiObject.new,
    body: tokenBody({'uid': userId, 'reason': reason}),
  );

  Future<ApiResponse<ApiObject>> removeFromBlacklist(
    String channelId,
    String userId,
  ) => object(
    method: 'DELETE',
    path:
        '/api/channel/${Uri.encodeComponent(channelId)}/blacklist/${Uri.encodeComponent(userId)}',
    model: ApiObject.new,
    body: tokenBody(),
  );

  Future<ApiResponse<ChannelSection>> createSection(
    String channelId,
    ChannelSectionRequest request,
  ) => object(
    method: 'POST',
    path: '/api/channel/${Uri.encodeComponent(channelId)}/sections',
    model: ChannelSection.new,
    body: tokenBody(request.toJson()),
  );

  Future<ApiResponse<ChannelSection>> updateSection(
    String channelId,
    String sectionId,
    ChannelSectionRequest request,
  ) => object(
    method: 'PUT',
    path:
        '/api/channel/${Uri.encodeComponent(channelId)}/sections/${Uri.encodeComponent(sectionId)}',
    model: ChannelSection.new,
    body: tokenBody(request.toJson()),
  );

  Future<ApiResponse<ApiObject>> deleteSection(
    String channelId,
    String sectionId,
  ) => object(
    method: 'DELETE',
    path:
        '/api/channel/${Uri.encodeComponent(channelId)}/sections/${Uri.encodeComponent(sectionId)}',
    model: ApiObject.new,
    body: tokenBody(),
  );

  Future<ApiResponse<ApiPage<ChannelNotice>>> notices(
    String channelId, {
    int offset = 0,
    int limit = 20,
  }) => page(
    method: 'GET',
    path: '/api/channel/${Uri.encodeComponent(channelId)}/notices',
    listKey: 'notices',
    model: ChannelNotice.new,
    query: {'offset': offset, 'num': limit},
  );

  Future<ApiResponse<ChannelNotice>> manageNotice(
    String channelId, {
    String? noticeId,
    required String method,
    JsonObject fields = const {},
  }) => object(
    method: method,
    path:
        '/api/channel/${Uri.encodeComponent(channelId)}/notices${noticeId == null ? '' : '/${Uri.encodeComponent(noticeId)}'}',
    model: ChannelNotice.new,
    body: tokenBody(fields),
  );

  Future<ApiResponse<ApiPage<ChannelPin>>> pins(
    String channelId, {
    int offset = 0,
    int limit = 20,
  }) => page(
    method: 'GET',
    path: '/api/channel/${Uri.encodeComponent(channelId)}/pins',
    listKey: 'pins',
    model: ChannelPin.new,
    query: tokenQuery({'offset': offset, 'num': limit}),
  );

  Future<ApiResponse<ChannelPin>> managePin(
    String channelId, {
    required String method,
    String? type,
    String? contentId,
    bool reorder = false,
    JsonObject fields = const {},
  }) => object(
    method: method,
    path:
        '/api/channel/${Uri.encodeComponent(channelId)}/pins${type == null || contentId == null ? '' : '/${Uri.encodeComponent(type)}/${Uri.encodeComponent(contentId)}'}${reorder ? '/sort' : ''}',
    model: ChannelPin.new,
    body: tokenBody(fields),
  );

  Future<ApiResponse<Channel>> updateChannel(
    String channelId,
    JsonObject fields,
  ) => object(
    method: 'PUT',
    path: '/api/channel/${Uri.encodeComponent(channelId)}',
    model: Channel.new,
    body: tokenBody(fields),
  );

  Future<ApiResponse<ApiObject>> requestTransferCode(
    String channelId,
  ) => object(
    method: 'POST',
    path:
        '/api/channel/${Uri.encodeComponent(channelId)}/transfer_verification_code',
    model: ApiObject.new,
    body: tokenBody(),
  );

  Future<ApiResponse<ApiPage<Channel>>> myChannels({
    int pageNumber = 1,
    int pageSize = 20,
  }) => page(
    method: 'GET',
    path: '/api/channel/my/channels',
    listKey: 'channels',
    model: Channel.new,
    query: tokenQuery({'page': pageNumber, 'limit': pageSize}),
  );

  Future<ApiResponse<ApiPage<Channel>>> following({
    int pageNumber = 1,
    int pageSize = 20,
  }) => page(
    method: 'GET',
    path: '/api/channel/following',
    listKey: 'channels',
    model: Channel.new,
    query: tokenQuery({'page': pageNumber, 'limit': pageSize}),
  );

  Future<ApiResponse<Channel>> create(JsonObject fields) => object(
    method: 'POST',
    path: '/api/channel/create',
    model: Channel.new,
    body: tokenBody(fields),
  );

  Future<ApiResponse<ApiObject>> addContent({
    required String channelId,
    required String type,
    required String contentId,
    String? sectionId,
  }) => object(
    method: 'POST',
    path: '/api/channel/${Uri.encodeComponent(channelId)}/content',
    model: ApiObject.new,
    body: tokenBody({
      'type': type,
      'content_id': contentId,
      'channel_section_id': sectionId,
    }),
  );

  Future<ApiResponse<ApiObject>> removeContent({
    required String channelId,
    required String type,
    required String contentId,
  }) => object(
    method: 'DELETE',
    path:
        '/api/channel/${Uri.encodeComponent(channelId)}/content/${Uri.encodeComponent(type)}/${Uri.encodeComponent(contentId)}',
    model: ApiObject.new,
    body: tokenBody(),
  );
}
