part of '../client.dart';

/// Video/blog comments and danmaku endpoints.
class CommentService extends _ApiService {
  /// Creates the comment and danmaku API for [client]. See
  /// [OttohubClient.comments].
  CommentService(super.client);

  /// Lists comments on [blogId].
  ///
  /// Use [parentCommentId] to load replies or leave it at zero for top-level
  /// comments. Set [includePinned] to request pinned comments.
  Future<ApiResponse<ApiPage<Comment>>> blogComments(
    String blogId, {
    int parentCommentId = 0,
    int offset = 0,
    int limit = 20,
    bool? ascending,
    bool includePinned = false,
  }) => page(
    method: 'GET',
    path: '/api/comment/blogs/${Uri.encodeComponent(blogId)}',
    listKey: 'comment_list',
    model: Comment.new,
    query: tokenQuery({
      'parent_bcid': parentCommentId,
      'offset': offset,
      'num': limit,
      'cid_asc': ascending == null ? null : (ascending ? 1 : 0),
      'include_pinned': includePinned ? 1 : null,
    }),
  );

  /// Posts Markdown [content] on [blogId]. Use zero for a top-level
  /// [parentCommentId].
  Future<ApiResponse<ApiObject>> addBlogComment({
    required String blogId,
    required int parentCommentId,
    required MarkdownText content,
  }) => object(
    method: 'POST',
    path: '/api/comment/blogs/${Uri.encodeComponent(blogId)}',
    model: ApiObject.new,
    body: tokenBody({
      'parent_bcid': parentCommentId,
      'content': content.source,
    }),
  );

  /// Lists comments on [videoId].
  ///
  /// Use [parentCommentId] to load replies or leave it at zero for top-level
  /// comments. Set [includePinned] to request pinned comments.
  Future<ApiResponse<ApiPage<Comment>>> videoComments(
    String videoId, {
    int parentCommentId = 0,
    int offset = 0,
    int limit = 20,
    bool? ascending,
    bool includePinned = false,
  }) => page(
    method: 'GET',
    path: '/api/comment/videos/${Uri.encodeComponent(videoId)}',
    listKey: 'comment_list',
    model: Comment.new,
    query: tokenQuery({
      'parent_vcid': parentCommentId,
      'offset': offset,
      'num': limit,
      'cid_asc': ascending == null ? null : (ascending ? 1 : 0),
      'include_pinned': includePinned ? 1 : null,
    }),
  );

  /// Posts Markdown [content] on [videoId]. Use zero for a top-level
  /// [parentCommentId].
  Future<ApiResponse<ApiObject>> addVideoComment({
    required String videoId,
    required int parentCommentId,
    required MarkdownText content,
  }) => object(
    method: 'POST',
    path: '/api/comment/videos/${Uri.encodeComponent(videoId)}',
    model: ApiObject.new,
    body: tokenBody({
      'parent_vcid': parentCommentId,
      'content': content.source,
    }),
  );

  /// Deletes the blog comment identified by [commentId].
  Future<ApiResponse<ApiObject>> deleteBlogComment(String commentId) => object(
    method: 'DELETE',
    path: '/api/comment/blog-comments/${Uri.encodeComponent(commentId)}',
    model: ApiObject.new,
    body: tokenBody(),
  );

  /// Deletes the video comment identified by [commentId].
  Future<ApiResponse<ApiObject>> deleteVideoComment(String commentId) => object(
    method: 'DELETE',
    path: '/api/comment/video-comments/${Uri.encodeComponent(commentId)}',
    model: ApiObject.new,
    body: tokenBody(),
  );

  /// Pins, unpins, or reorders a pinned blog comment.
  ///
  /// Use `POST` or `DELETE` as [method] to pin or unpin. Use `PUT` with
  /// [pinOrder] to change the sort order.
  Future<ApiResponse<ApiObject>> manageBlogCommentPin(
    String commentId, {
    required String method,
    int? pinOrder,
  }) => object(
    method: method,
    path:
        '/api/comment/blog-comments/${Uri.encodeComponent(commentId)}/pin${method == 'PUT' ? '/sort' : ''}',
    model: ApiObject.new,
    body: tokenBody({'pin_order': pinOrder}),
  );

  /// Pins, unpins, or reorders a pinned video comment.
  ///
  /// Use `POST` or `DELETE` as [method] to pin or unpin. Use `PUT` with
  /// [pinOrder] to change the sort order.
  Future<ApiResponse<ApiObject>> manageVideoCommentPin(
    String commentId, {
    required String method,
    int? pinOrder,
  }) => object(
    method: method,
    path:
        '/api/comment/video-comments/${Uri.encodeComponent(commentId)}/pin${method == 'PUT' ? '/sort' : ''}',
    model: ApiObject.new,
    body: tokenBody({'pin_order': pinOrder}),
  );

  /// Reports [danmakuId] with the supplied [reason].
  Future<ApiResponse<ApiObject>> reportDanmaku({
    required String danmakuId,
    required String reason,
  }) => object(
    method: 'POST',
    path: '/api/moderation/danmakus/${Uri.encodeComponent(danmakuId)}/report',
    model: ApiObject.new,
    body: tokenBody({'reason': reason}),
  );

  /// Loads timed danmaku for [videoId].
  Future<ApiResponse<ApiPage<Danmaku>>> danmaku(String videoId) => page(
    method: 'GET',
    path: '/api/danmaku/${Uri.encodeComponent(videoId)}',
    listKey: 'data',
    allowBareList: true,
    model: Danmaku.new,
  );

  /// Posts a danmaku at [time] in the video with the supplied display settings.
  ///
  /// [mode] is 1 (scroll), 4 (bottom) or 5 (top). [color] uses RGB or ARGB.
  /// [fontSize] is in pixels. Set [render] to 0 for the default renderer.
  Future<ApiResponse<ApiObject>> sendDanmaku({
    required String videoId,
    required String text,
    required num time,
    required int mode,
    required int color,
    required num fontSize,
    required int render,
  }) => object(
    method: 'POST',
    path: '/api/danmaku',
    model: ApiObject.new,
    body: tokenBody({
      'vid': int.parse(videoId),
      'text': text,
      'time': time,
      'mode': switch (mode) {
        1 => 'scroll',
        4 => 'bottom',
        5 => 'top',
        _ => throw ArgumentError.value(mode, 'mode'),
      },
      // The read endpoint adds a leading '#', but POST rejects it.
      'color': (color & 0xffffff).toRadixString(16).padLeft(6, '0'),
      'font_size': '${fontSize.toString().replaceFirst(RegExp(r'\.0$'), '')}px',
      'render': render == 0 ? '' : render.toString(),
    }),
  );

  /// Deletes the danmaku identified by [danmakuId].
  Future<ApiResponse<ApiObject>> deleteDanmaku(String danmakuId) => object(
    method: 'DELETE',
    path: '/api/danmaku/${Uri.encodeComponent(danmakuId)}',
    model: ApiObject.new,
    body: tokenBody(),
  );
}
