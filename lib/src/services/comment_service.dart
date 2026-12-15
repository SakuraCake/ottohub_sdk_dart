part of '../client.dart';

/// Video/blog comments and danmaku endpoints.
class CommentService extends _ApiService {
  CommentService(super.client);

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

  Future<ApiResponse<ApiObject>> deleteBlogComment(String commentId) => object(
    method: 'DELETE',
    path: '/api/comment/blog-comments/${Uri.encodeComponent(commentId)}',
    model: ApiObject.new,
    body: tokenBody(),
  );

  Future<ApiResponse<ApiObject>> deleteVideoComment(String commentId) => object(
    method: 'DELETE',
    path: '/api/comment/video-comments/${Uri.encodeComponent(commentId)}',
    model: ApiObject.new,
    body: tokenBody(),
  );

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

  Future<ApiResponse<ApiObject>> reportDanmaku({
    required String danmakuId,
    required String reason,
  }) => object(
    method: 'POST',
    path: '/api/moderation/danmakus/${Uri.encodeComponent(danmakuId)}/report',
    model: ApiObject.new,
    body: tokenBody({'reason': reason}),
  );

  Future<ApiResponse<ApiPage<Danmaku>>> danmaku(String videoId) => page(
    method: 'GET',
    path: '/api/danmaku/${Uri.encodeComponent(videoId)}',
    listKey: 'data',
    model: Danmaku.new,
  );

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
      'vid': videoId,
      'text': text,
      'time': time,
      'mode': mode,
      'color': color,
      'font_size': fontSize,
      'render': render,
    }),
  );

  Future<ApiResponse<ApiObject>> deleteDanmaku(String danmakuId) => object(
    method: 'DELETE',
    path: '/api/danmaku/${Uri.encodeComponent(danmakuId)}',
    model: ApiObject.new,
    body: tokenBody(),
  );
}
