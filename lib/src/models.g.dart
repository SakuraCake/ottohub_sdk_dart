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
    );

Map<String, dynamic> _$LoginResultFieldsToJson(_LoginResultFields instance) =>
    <String, dynamic>{'uid': ?instance.userId, 'token': ?instance.token};

_ProfileFields _$ProfileFieldsFromJson(Map<String, dynamic> json) =>
    _ProfileFields(
      userId: readApiString(json['uid']),
      username: json['username'] as String?,
      email: json['email'] as String?,
      intro: json['intro'] as String?,
    );

Map<String, dynamic> _$ProfileFieldsToJson(_ProfileFields instance) =>
    <String, dynamic>{
      'uid': ?instance.userId,
      'username': ?instance.username,
      'email': ?instance.email,
      'intro': ?instance.intro,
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
);

Map<String, dynamic> _$MediaFieldsToJson(_MediaFields instance) =>
    <String, dynamic>{
      'media_id': ?instance.id,
      'title': ?instance.title,
      'extension': ?instance.extension,
      'cover_url': ?instance.coverUrl,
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
