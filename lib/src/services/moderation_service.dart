part of '../client.dart';

/// Moderation queues, reports, decisions, appeals, and audit logs.
class ModerationService extends _ApiService {
  ModerationService(super.client);

  static const queueKinds = <String>{
    'videos',
    'blogs',
    'seigas',
    'avatars',
    'covers',
    'covers-h',
    'covers-v',
    'danmakus',
    'video-comments',
    'blog-comments',
    'seiga-comments',
  };

  Future<ApiResponse<ApiPage<ModerationQueueItem>>> queue(
    String kind, {
    int offset = 0,
    int limit = 20,
    bool includeVoted = false,
  }) {
    _checkKind(kind, queueKinds);
    return page(
      method: 'GET',
      path: '/api/moderation/$kind',
      listKey: _queueKey(kind),
      model: ModerationQueueItem.new,
      query: tokenQuery({
        'offset': offset,
        'num': limit,
        'include_voted': includeVoted ? 1 : null,
      }),
    );
  }

  Future<ApiResponse<ApiObject>> decide({
    required String kind,
    required String id,
    required bool approve,
    String? reason,
  }) {
    _checkKind(kind, queueKinds);
    return object(
      method: 'PUT',
      path:
          '/api/moderation/$kind/${Uri.encodeComponent(id)}/${approve ? 'approve' : 'reject'}',
      model: ApiObject.new,
      body: tokenBody({'reason': reason}),
    );
  }

  Future<ApiResponse<ApiObject>> report({
    required String kind,
    required String id,
    required String reason,
  }) {
    const kinds = {
      'videos',
      'blogs',
      'video-comments',
      'blog-comments',
      'avatars',
      'covers-h',
      'covers-v',
      'danmakus',
    };
    _checkKind(kind, kinds);
    return object(
      method: 'POST',
      path: '/api/moderation/$kind/${Uri.encodeComponent(id)}/report',
      model: ApiObject.new,
      body: tokenBody({'reason': reason}),
    );
  }

  Future<ApiResponse<ApiObject>> appeal({
    required String kind,
    required String id,
    String? reason,
  }) {
    const kinds = {
      'video',
      'blog',
      'video-comment',
      'blog-comment',
      'danmaku',
      'avatar',
      'cover',
      'cover-h',
      'cover-v',
    };
    _checkKind(kind, kinds);
    return object(
      method: 'POST',
      path: '/api/moderation/$kind/${Uri.encodeComponent(id)}/appeal',
      model: ApiObject.new,
      body: tokenBody({'reason': reason}),
    );
  }

  Future<ApiResponse<ApiPage<ModerationLog>>> logs({
    int offset = 0,
    int limit = 20,
    String? auditType,
    String? action,
    bool? isRead,
  }) => page(
    method: 'GET',
    path: '/api/moderation/logs',
    listKey: 'logs',
    model: ModerationLog.new,
    query: tokenQuery({
      'offset': offset,
      'num': limit,
      'audit_type': auditType,
      'action': action,
      'is_read': isRead == null ? null : (isRead ? 1 : 0),
    }),
  );

  Future<ApiResponse<ApiObject>> unreadCount() => object(
    method: 'GET',
    path: '/api/moderation/logs/unread-count',
    model: ApiObject.new,
    query: tokenQuery(null),
  );

  static void _checkKind(String kind, Set<String> allowed) {
    if (!allowed.contains(kind)) throw ArgumentError.value(kind, 'kind');
  }

  static String _queueKey(String kind) => switch (kind) {
    'videos' => 'video_list',
    'blogs' => 'blog_list',
    'seigas' => 'seiga_list',
    'avatars' => 'avatar_list',
    'covers' || 'covers-h' || 'covers-v' => 'cover_list',
    'danmakus' => 'danmaku_list',
    'video-comments' => 'comment_list',
    'blog-comments' => 'comment_list',
    'seiga-comments' => 'comment_list',
    _ => 'list',
  };
}
