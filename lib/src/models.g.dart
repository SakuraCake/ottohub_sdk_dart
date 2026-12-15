// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'models.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_VideoFields _$VideoFieldsFromJson(Map<String, dynamic> json) => _VideoFields(
  id: readApiString(json['vid']),
  title: json['title'] as String?,
  coverUrl: json['cover_url'] as String?,
  userId: readApiString(json['uid']),
);

Map<String, dynamic> _$VideoFieldsToJson(_VideoFields instance) =>
    <String, dynamic>{
      'vid': ?instance.id,
      'title': ?instance.title,
      'cover_url': ?instance.coverUrl,
      'uid': ?instance.userId,
    };

_BlogFields _$BlogFieldsFromJson(Map<String, dynamic> json) => _BlogFields(
  id: readApiString(json['bid']),
  title: json['title'] as String?,
  content: json['content'] as String?,
  userId: readApiString(json['uid']),
);

Map<String, dynamic> _$BlogFieldsToJson(_BlogFields instance) =>
    <String, dynamic>{
      'bid': ?instance.id,
      'title': ?instance.title,
      'content': ?instance.content,
      'uid': ?instance.userId,
    };

_PostFields _$PostFieldsFromJson(Map<String, dynamic> json) => _PostFields(
  id: readApiString(json['bid']),
  userId: readApiString(json['uid']),
  title: json['title'] as String?,
  content: json['content'] as String?,
  time: json['time'] as String?,
  likeCount: readApiInt(json['like_count']),
  favoriteCount: readApiInt(json['favorite_count']),
  viewCount: readApiInt(json['view_count']),
  username: json['username'] as String?,
  avatarUrl: json['avatar_url'] as String?,
  commentCount: readApiInt(json['comment_count']),
  attachedVideoId: readApiString(json['attached_vid']),
  isGore: readApiInt(json['is_gore']),
  blogType: json['blog_type'] as String?,
  forwardedPostId: readApiString(json['forward_bid']),
  contentType: json['content_type'] as String?,
);

Map<String, dynamic> _$PostFieldsToJson(_PostFields instance) =>
    <String, dynamic>{
      'bid': ?instance.id,
      'uid': ?instance.userId,
      'title': ?instance.title,
      'content': ?instance.content,
      'time': ?instance.time,
      'like_count': ?instance.likeCount,
      'favorite_count': ?instance.favoriteCount,
      'view_count': ?instance.viewCount,
      'username': ?instance.username,
      'avatar_url': ?instance.avatarUrl,
      'comment_count': ?instance.commentCount,
      'attached_vid': ?instance.attachedVideoId,
      'is_gore': ?instance.isGore,
      'blog_type': ?instance.blogType,
      'forward_bid': ?instance.forwardedPostId,
      'content_type': ?instance.contentType,
    };

_UserFields _$UserFieldsFromJson(Map<String, dynamic> json) => _UserFields(
  id: readApiString(json['uid']),
  username: json['username'] as String?,
  avatarUrl: json['avatar_url'] as String?,
);

Map<String, dynamic> _$UserFieldsToJson(_UserFields instance) =>
    <String, dynamic>{
      'uid': ?instance.id,
      'username': ?instance.username,
      'avatar_url': ?instance.avatarUrl,
    };

_LoginResultFields _$LoginResultFieldsFromJson(Map<String, dynamic> json) =>
    _LoginResultFields(
      userId: readApiString(json['uid']),
      token: json['token'] as String?,
      email: json['email'] as String?,
      avatarUrl: json['avatar_url'] as String?,
      coverUrl: json['cover_url'] as String?,
    );

Map<String, dynamic> _$LoginResultFieldsToJson(_LoginResultFields instance) =>
    <String, dynamic>{
      'uid': ?instance.userId,
      'token': ?instance.token,
      'email': ?instance.email,
      'avatar_url': ?instance.avatarUrl,
      'cover_url': ?instance.coverUrl,
    };

_LiveLoginFields _$LiveLoginFieldsFromJson(Map<String, dynamic> json) =>
    _LiveLoginFields(token: json['session_token'] as String?);

Map<String, dynamic> _$LiveLoginFieldsToJson(_LiveLoginFields instance) =>
    <String, dynamic>{'session_token': ?instance.token};

_LiveStreamFields _$LiveStreamFieldsFromJson(Map<String, dynamic> json) =>
    _LiveStreamFields(
      id: json['uuid'] as String?,
      title: json['title'] as String?,
      coverUrl: json['cover'] as String?,
      intro: json['intro'] as String?,
      visibility: readApiInt(json['visibility']),
      isGore: readApiInt(json['is_gore']),
      ownerId: readApiInt(json['owner_uid']),
      ownerName: json['owner_name'] as String?,
      avatarUrl: json['avatar'] as String?,
      online: readApiBool(json['online']),
      viewers: readApiInt(json['viewers']),
      liveSource: readApiInt(json['live_source']),
      streamUrl: json['stream'] as String?,
      hlsUrl: json['hls'] as String?,
      tags: json['tags'] as List<dynamic>?,
    );

Map<String, dynamic> _$LiveStreamFieldsToJson(_LiveStreamFields instance) =>
    <String, dynamic>{
      'uuid': ?instance.id,
      'title': ?instance.title,
      'cover': ?instance.coverUrl,
      'intro': ?instance.intro,
      'visibility': ?instance.visibility,
      'is_gore': ?instance.isGore,
      'owner_uid': ?instance.ownerId,
      'owner_name': ?instance.ownerName,
      'avatar': ?instance.avatarUrl,
      'online': ?instance.online,
      'viewers': ?instance.viewers,
      'live_source': ?instance.liveSource,
      'stream': ?instance.streamUrl,
      'hls': ?instance.hlsUrl,
      'tags': ?instance.tags,
    };

_LivePlayLineFields _$LivePlayLineFieldsFromJson(Map<String, dynamic> json) =>
    _LivePlayLineFields(
      name: json['name'] as String?,
      baseUrl: json['base'] as String?,
    );

Map<String, dynamic> _$LivePlayLineFieldsToJson(_LivePlayLineFields instance) =>
    <String, dynamic>{'name': ?instance.name, 'base': ?instance.baseUrl};

_ProfileFields _$ProfileFieldsFromJson(Map<String, dynamic> json) =>
    _ProfileFields(
      userId: readApiString(json['uid']),
      username: json['username'] as String?,
      email: json['email'] as String?,
      intro: json['intro'] as String?,
      phone: json['phone'] as String?,
      qq: json['qq'] as String?,
      sex: json['sex'] as String?,
      createdAt: json['time'] as String?,
      honour: json['honour'] as String?,
      experience: readApiInt(json['experience']),
      isAdmin: readApiBool(json['is_admin']),
      auditStatus: readApiInt(json['is_audit']),
      showSeigaGore: readApiBool(json['show_seiga_gore']),
      allowPasswordLogin: readApiBool(json['allow_password_login']),
    );

Map<String, dynamic> _$ProfileFieldsToJson(_ProfileFields instance) =>
    <String, dynamic>{
      'uid': ?instance.userId,
      'username': ?instance.username,
      'email': ?instance.email,
      'intro': ?instance.intro,
      'phone': ?instance.phone,
      'qq': ?instance.qq,
      'sex': ?instance.sex,
      'time': ?instance.createdAt,
      'honour': ?instance.honour,
      'experience': ?instance.experience,
      'is_admin': ?instance.isAdmin,
      'is_audit': ?instance.auditStatus,
      'show_seiga_gore': ?instance.showSeigaGore,
      'allow_password_login': ?instance.allowPasswordLogin,
    };

_SeigaFields _$SeigaFieldsFromJson(Map<String, dynamic> json) => _SeigaFields(
  id: readApiInt(json['sid']),
  title: json['title'] as String?,
  coverUrl: json['cover_url'] as String?,
  pageCount: readApiInt(json['page_count']),
);

Map<String, dynamic> _$SeigaFieldsToJson(_SeigaFields instance) =>
    <String, dynamic>{
      'sid': ?instance.id,
      'title': ?instance.title,
      'cover_url': ?instance.coverUrl,
      'page_count': ?instance.pageCount,
    };

_MediaFields _$MediaFieldsFromJson(Map<String, dynamic> json) => _MediaFields(
  id: readApiString(json['media_id']),
  title: json['title'] as String?,
  extension: json['extension'] as String?,
  coverUrl: json['cover_url'] as String?,
  userId: readApiString(json['uid']),
  tag: json['tag'] as String?,
  originalSource: json['original_source'] as String?,
  mediaType: json['media_type'] as String?,
  copyrightType: json['copyright_type'] as String?,
  fileSize: readApiInt(json['file_size']),
  createdAt: json['created_at'] as String?,
  username: json['username'] as String?,
  avatarUrl: json['avatar_url'] as String?,
  intro: json['intro'] as String?,
);

Map<String, dynamic> _$MediaFieldsToJson(_MediaFields instance) =>
    <String, dynamic>{
      'media_id': ?instance.id,
      'title': ?instance.title,
      'extension': ?instance.extension,
      'cover_url': ?instance.coverUrl,
      'uid': ?instance.userId,
      'tag': ?instance.tag,
      'original_source': ?instance.originalSource,
      'media_type': ?instance.mediaType,
      'copyright_type': ?instance.copyrightType,
      'file_size': ?instance.fileSize,
      'created_at': ?instance.createdAt,
      'username': ?instance.username,
      'avatar_url': ?instance.avatarUrl,
      'intro': ?instance.intro,
    };

_MediaDirectoryListingFields _$MediaDirectoryListingFieldsFromJson(
  Map<String, dynamic> json,
) => _MediaDirectoryListingFields(
  objectKey: json['object_key'] as String?,
  directories: json['directories'] as List<dynamic>?,
  files: json['files'] as List<dynamic>?,
);

Map<String, dynamic> _$MediaDirectoryListingFieldsToJson(
  _MediaDirectoryListingFields instance,
) => <String, dynamic>{
  'object_key': ?instance.objectKey,
  'directories': ?instance.directories,
  'files': ?instance.files,
};

_MediaFileFields _$MediaFileFieldsFromJson(Map<String, dynamic> json) =>
    _MediaFileFields(
      mediaId: readApiString(json['media_id']),
      name: json['name'] as String?,
      extension: json['extension'] as String?,
      fileSize: readApiInt(json['file_size']),
      createdAt: json['created_at'] as String?,
      auditStatus: json['audit_status'] as String?,
    );

Map<String, dynamic> _$MediaFileFieldsToJson(_MediaFileFields instance) =>
    <String, dynamic>{
      'media_id': ?instance.mediaId,
      'name': ?instance.name,
      'extension': ?instance.extension,
      'file_size': ?instance.fileSize,
      'created_at': ?instance.createdAt,
      'audit_status': ?instance.auditStatus,
    };

_DownloadReleaseFields _$DownloadReleaseFieldsFromJson(
  Map<String, dynamic> json,
) => _DownloadReleaseFields(
  version: json['version'] as String?,
  url: json['url'] as String?,
  size: readApiInt(json['size']),
  forceMinVersion: json['forceMinVersion'] as String?,
  changelog: json['changelog'] as String?,
);

Map<String, dynamic> _$DownloadReleaseFieldsToJson(
  _DownloadReleaseFields instance,
) => <String, dynamic>{
  'version': ?instance.version,
  'url': ?instance.url,
  'size': ?instance.size,
  'forceMinVersion': ?instance.forceMinVersion,
  'changelog': ?instance.changelog,
};

_ChannelFields _$ChannelFieldsFromJson(Map<String, dynamic> json) =>
    _ChannelFields(
      id: readApiString(json['channel_id']),
      name: json['channel_name'] as String?,
      ownerId: readApiString(json['owner_uid']),
    );

Map<String, dynamic> _$ChannelFieldsToJson(_ChannelFields instance) =>
    <String, dynamic>{
      'channel_id': ?instance.id,
      'channel_name': ?instance.name,
      'owner_uid': ?instance.ownerId,
    };

_ChannelSectionFields _$ChannelSectionFieldsFromJson(
  Map<String, dynamic> json,
) => _ChannelSectionFields(
  id: readApiString(json['section_id']),
  name: json['section_name'] as String?,
  description: json['description'] as String?,
  iconUrl: json['icon_url'] as String?,
  sortOrder: readApiInt(json['sort_order']),
);

Map<String, dynamic> _$ChannelSectionFieldsToJson(
  _ChannelSectionFields instance,
) => <String, dynamic>{
  'section_id': ?instance.id,
  'section_name': ?instance.name,
  'description': ?instance.description,
  'icon_url': ?instance.iconUrl,
  'sort_order': ?instance.sortOrder,
};

_ChannelMemberFields _$ChannelMemberFieldsFromJson(Map<String, dynamic> json) =>
    _ChannelMemberFields(
      userId: readApiString(json['uid']),
      username: json['username'] as String?,
      avatarUrl: json['avatar_url'] as String?,
      role: json['role'] as String?,
      status: json['status'] as String?,
      joinedAt: json['created_at'] as String?,
    );

Map<String, dynamic> _$ChannelMemberFieldsToJson(
  _ChannelMemberFields instance,
) => <String, dynamic>{
  'uid': ?instance.userId,
  'username': ?instance.username,
  'avatar_url': ?instance.avatarUrl,
  'role': ?instance.role,
  'status': ?instance.status,
  'created_at': ?instance.joinedAt,
};

_ChannelNoticeFields _$ChannelNoticeFieldsFromJson(Map<String, dynamic> json) =>
    _ChannelNoticeFields(
      id: readApiString(json['notice_id']),
      title: json['title'] as String?,
      content: json['content'] as String?,
      sortOrder: readApiInt(json['sort_order']),
      createdAt: json['created_at'] as String?,
    );

Map<String, dynamic> _$ChannelNoticeFieldsToJson(
  _ChannelNoticeFields instance,
) => <String, dynamic>{
  'notice_id': ?instance.id,
  'title': ?instance.title,
  'content': ?instance.content,
  'sort_order': ?instance.sortOrder,
  'created_at': ?instance.createdAt,
};

_ChannelContentFields _$ChannelContentFieldsFromJson(
  Map<String, dynamic> json,
) => _ChannelContentFields(
  type: json['type'] as String?,
  contentId: readApiString(json['content_id']),
  sectionId: readApiString(json['channel_section_id']),
  sortOrder: readApiInt(json['sort_order']),
  title: json['title'] as String?,
  coverUrl: json['cover_url'] as String?,
);

Map<String, dynamic> _$ChannelContentFieldsToJson(
  _ChannelContentFields instance,
) => <String, dynamic>{
  'type': ?instance.type,
  'content_id': ?instance.contentId,
  'channel_section_id': ?instance.sectionId,
  'sort_order': ?instance.sortOrder,
  'title': ?instance.title,
  'cover_url': ?instance.coverUrl,
};

_ChannelPinFields _$ChannelPinFieldsFromJson(Map<String, dynamic> json) =>
    _ChannelPinFields(
      type: json['type'] as String?,
      contentId: readApiString(json['content_id']),
      sortOrder: readApiInt(json['sort_order']),
      title: json['title'] as String?,
    );

Map<String, dynamic> _$ChannelPinFieldsToJson(_ChannelPinFields instance) =>
    <String, dynamic>{
      'type': ?instance.type,
      'content_id': ?instance.contentId,
      'sort_order': ?instance.sortOrder,
      'title': ?instance.title,
    };

_ChannelBlacklistFields _$ChannelBlacklistFieldsFromJson(
  Map<String, dynamic> json,
) => _ChannelBlacklistFields(
  userId: readApiString(json['uid']),
  username: json['username'] as String?,
  reason: json['reason'] as String?,
  reasonVisible: readApiBool(json['reason_visible']),
);

Map<String, dynamic> _$ChannelBlacklistFieldsToJson(
  _ChannelBlacklistFields instance,
) => <String, dynamic>{
  'uid': ?instance.userId,
  'username': ?instance.username,
  'reason': ?instance.reason,
  'reason_visible': ?instance.reasonVisible,
};

_CommentFields _$CommentFieldsFromJson(Map<String, dynamic> json) =>
    _CommentFields(
      content: json['content'] as String?,
      userId: readApiString(json['uid']),
    );

Map<String, dynamic> _$CommentFieldsToJson(_CommentFields instance) =>
    <String, dynamic>{'content': ?instance.content, 'uid': ?instance.userId};

_DanmakuFields _$DanmakuFieldsFromJson(Map<String, dynamic> json) =>
    _DanmakuFields(
      id: readApiString(json['danmaku_id']),
      text: json['text'] as String?,
      time: readApiNum(json['time']),
    );

Map<String, dynamic> _$DanmakuFieldsToJson(_DanmakuFields instance) =>
    <String, dynamic>{
      'danmaku_id': ?instance.id,
      'text': ?instance.text,
      'time': ?instance.time,
    };

Map<String, dynamic> _$ProfileUpdateRequestToJson(
  ProfileUpdateRequest instance,
) => <String, dynamic>{
  'username': ?instance.username,
  'email': ?instance.email,
  'phone': ?instance.phone,
  'qq': ?instance.qq,
  'intro': ?_markdownSource(instance.intro),
  'sex': ?instance.sex,
  'honour': ?instance.honour,
  'show_seiga_gore': ?instance.showSeigaGore,
  'allow_password_login': ?instance.allowPasswordLogin,
};

Map<String, dynamic> _$ChannelSectionRequestToJson(
  ChannelSectionRequest instance,
) => <String, dynamic>{
  'section_name': ?instance.name,
  'description': ?_markdownSource(instance.description),
  'icon_url': ?instance.iconUrl,
  'sort_order': ?instance.sortOrder,
};

Map<String, dynamic> _$MediaUpdateRequestToJson(MediaUpdateRequest instance) =>
    <String, dynamic>{
      'title': ?instance.title,
      'intro': ?_markdownSource(instance.intro),
      'tag': ?instance.tag,
      'cover_url': ?instance.coverUrl,
    };
