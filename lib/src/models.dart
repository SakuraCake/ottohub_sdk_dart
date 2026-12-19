import 'dart:collection';

import 'config.dart';
import 'markdown_text.dart';

import 'package:json_annotation/json_annotation.dart';

part 'models.g.dart';

/// A JSON object returned by OTTOhub.
typedef JsonObject = Map<String, Object?>;

/// Converts an untyped JSON value to a string-keyed object.
JsonObject asJsonObject(Object? value) {
  if (value is! Map) {
    throw FormatException(
      'Expected a JSON object, received ${value.runtimeType}.',
    );
  }
  return value.map((key, value) => MapEntry(key.toString(), value));
}

/// Reads an API integer represented as an integer, number, or numeric string.
int? readApiInt(Object? value) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value);
  return null;
}

/// Reads an API number represented as a number or numeric string.
num? readApiNum(Object? value) {
  if (value is num) return value;
  if (value is String) return num.tryParse(value);
  return null;
}

/// Reads an API string, preserving numeric identifiers returned as numbers.
String? readApiString(Object? value) => value?.toString();

/// Reads common boolean, numeric, and string boolean encodings.
bool? readApiBool(Object? value) {
  if (value is bool) return value;
  if (value is num) {
    if (value == 1) return true;
    if (value == 0) return false;
  }
  if (value is String) {
    final normalized = value.toLowerCase();
    if (normalized == '1' || normalized == 'true') return true;
    if (normalized == '0' || normalized == 'false') return false;
  }
  return null;
}

/// Validates declared model fields or normalizes their common API encodings.
Map<String, dynamic> _prepareApiModelJson(
  JsonObject json, {
  required JsonParsingMode parsingMode,
  Set<String> stringFields = const {},
  Set<String> integerFields = const {},
  Set<String> numberFields = const {},
  Set<String> boolFields = const {},
  Set<String> listFields = const {},
}) {
  final prepared = Map<String, dynamic>.from(json);
  for (final key in stringFields) {
    final value = prepared[key];
    if (value == null) continue;
    if (parsingMode == JsonParsingMode.strict && value is! String) {
      throw FormatException('Expected "$key" to be a string.');
    }
    if (parsingMode == JsonParsingMode.lenient) {
      prepared[key] = readApiString(value);
    }
  }
  for (final key in integerFields) {
    final value = prepared[key];
    if (value == null) continue;
    if (parsingMode == JsonParsingMode.strict && value is! int) {
      throw FormatException('Expected "$key" to be an integer.');
    }
    if (parsingMode == JsonParsingMode.lenient) {
      prepared[key] = readApiInt(value);
    }
  }
  for (final key in numberFields) {
    final value = prepared[key];
    if (value == null) continue;
    if (parsingMode == JsonParsingMode.strict && value is! num) {
      throw FormatException('Expected "$key" to be a number.');
    }
    if (parsingMode == JsonParsingMode.lenient) {
      prepared[key] = readApiNum(value);
    }
  }
  for (final key in boolFields) {
    final value = prepared[key];
    if (value == null) continue;
    if (parsingMode == JsonParsingMode.strict && value is! bool) {
      throw FormatException('Expected "$key" to be a boolean.');
    }
    if (parsingMode == JsonParsingMode.lenient) {
      prepared[key] = readApiBool(value);
    }
  }
  for (final key in listFields) {
    final value = prepared[key];
    if (value == null) continue;
    if (parsingMode == JsonParsingMode.strict && value is! List) {
      throw FormatException('Expected "$key" to be a list.');
    }
    if (parsingMode == JsonParsingMode.lenient && value is! List) {
      prepared[key] = null;
    }
  }
  return prepared;
}

/// OTTOhub experience tiers. A missing experience value is not level zero.
enum UserLevel {
  zero('ZERO', 0),
  uno('UNO', 50),
  due('DUE', 500),
  tre('TRE', 1000),
  quattro('QUATTRO', 3000),
  cinque('CINQUE', 8000),
  sei('SEI', 15000),
  sette('SETTE', 30000),
  otto('OTTO', 80000);

  const UserLevel(this.label, this.minimum);
  final String label;
  final int minimum;
  UserLevel? get next => index + 1 < values.length ? values[index + 1] : null;

  static UserLevel fromExperience(int experience) => values.lastWhere(
    (tier) => tier.minimum <= experience,
    orElse: () => zero,
  );
}

/// Preserves response fields while offering typed accessors for known fields.
class ApiObject {
  /// Available for records with author experience, including profiles.
  UserLevel? get userLevel {
    final points = integer('experience');
    return points == null ? null : UserLevel.fromExperience(points);
  }

  /// Creates a model from a JSON object.
  ApiObject(JsonObject json, {this.parsingMode = JsonParsingMode.lenient})
    : json = UnmodifiableMapView(json);

  /// Decoded fields including unknown keys. See [ApiResponse.raw] for unfiltered input.
  final JsonObject json;

  /// JSON compatibility mode used to parse this model.
  final JsonParsingMode parsingMode;

  /// Reads a field by name.
  Object? operator [](String key) => json[key];

  /// Reads a string field.
  String? string(String key) {
    final value = json[key];
    return value?.toString();
  }

  /// Reads an integer field, accepting numeric strings used by the API.
  int? integer(String key) {
    return readApiInt(json[key]);
  }

  /// Reads a number field, accepting numeric strings used by the API.
  num? number(String key) => readApiNum(json[key]);

  /// Reads a nullable numeric field as a double.
  double? decimal(String key) => number(key)?.toDouble();

  /// Reads a boolean field, accepting common integer and string encodings.
  bool? boolean(String key) {
    final value = json[key];
    if (value is bool) return value;
    if (value is num) return value != 0;
    if (value is String) {
      if (value == '1' || value.toLowerCase() == 'true') return true;
      if (value == '0' || value.toLowerCase() == 'false') return false;
    }
    return null;
  }

  /// Reads a list field.
  List<Object?>? list(String key) =>
      json[key] is List<Object?> ? json[key] as List<Object?> : null;

  /// Reads a nested object field.
  JsonObject? object(String key) {
    final value = json[key];
    return value is Map ? asJsonObject(value) : null;
  }

  /// Reads a text field as Markdown while preserving its original source.
  MarkdownText? markdown(String key) {
    final value = json[key];
    return value is String ? MarkdownText(value) : null;
  }

  /// Converts this model back to JSON.
  JsonObject toJson() => Map<String, Object?>.from(json);

  /// Merges generated known fields into the preserved response object.
  JsonObject mergeJson(JsonObject generatedFields) => {
    ...json,
    ...generatedFields,
  };
}

/// An API object that validates observed response fields in strict mode.
class _ObservedApiObject extends ApiObject {
  _ObservedApiObject(
    JsonObject json, {
    required JsonParsingMode parsingMode,
    Set<String> strings = const {},
    Set<String> integers = const {},
    Set<String> booleans = const {},
    Set<String> objects = const {},
    Set<String> lists = const {},
  }) : super(json, parsingMode: parsingMode) {
    if (parsingMode != JsonParsingMode.strict) return;
    for (final key in strings) {
      if (json[key] != null && json[key] is! String) {
        throw FormatException('Expected "$key" to be a string.');
      }
    }
    for (final key in integers) {
      if (json[key] != null && json[key] is! int) {
        throw FormatException('Expected "$key" to be an integer.');
      }
    }
    for (final key in booleans) {
      if (json[key] != null && json[key] is! bool) {
        throw FormatException('Expected "$key" to be a boolean.');
      }
    }
    for (final key in objects) {
      if (json[key] != null && json[key] is! Map) {
        throw FormatException('Expected "$key" to be an object.');
      }
    }
    for (final key in lists) {
      if (json[key] != null && json[key] is! List) {
        throw FormatException('Expected "$key" to be a list.');
      }
    }
  }
}

/// Generic model for video records.
class Video extends ApiObject {
  /// Creates a video model.
  Video(super.json, {super.parsingMode = JsonParsingMode.lenient})
    : _fields = _VideoFields.fromJson(json, parsingMode: parsingMode);

  final _VideoFields _fields;

  String? get id => _fields.id;
  String? get title => _fields.title;
  MarkdownText? get markdownTitle => markdown('title');
  MarkdownText? get markdownDescription => markdown('description');
  String? get coverUrl => _fields.coverUrl;
  String? get userId => _fields.userId;

  @override
  JsonObject toJson() => mergeJson(_fields.toJson());
}

/// Generic model for blog or mobile post records.
class Blog extends ApiObject {
  /// Creates a blog model.
  Blog(super.json, {super.parsingMode = JsonParsingMode.lenient})
    : _fields = _BlogFields.fromJson(json, parsingMode: parsingMode);

  final _BlogFields _fields;

  String? get id => _fields.id;
  String? get title => _fields.title;
  MarkdownText? get markdownTitle => markdown('title');
  String? get content => _fields.content;
  MarkdownText? get markdownContent => markdown('content');
  String? get userId => _fields.userId;

  @override
  JsonObject toJson() => mergeJson(_fields.toJson());
}

/// Mobile post-feed record returned by `/api/posts/...` routes.
class Post extends ApiObject {
  /// Creates a post model.
  Post(super.json, {super.parsingMode = JsonParsingMode.lenient})
    : _fields = _PostFields.fromJson(json, parsingMode: parsingMode);

  final _PostFields _fields;

  String? get id => _fields.id;
  String? get userId => _fields.userId;
  String? get title => _fields.title;
  MarkdownText? get markdownTitle => markdown('title');
  String? get content => _fields.content;
  MarkdownText? get markdownContent => markdown('content');
  String? get time => _fields.time;
  int? get likeCount => _fields.likeCount;
  int? get favoriteCount => _fields.favoriteCount;
  int? get viewCount => _fields.viewCount;
  String? get username => _fields.username;
  String? get avatarUrl => _fields.avatarUrl;
  int? get commentCount => _fields.commentCount;
  String? get attachedVideoId => _fields.attachedVideoId;
  int? get isGore => _fields.isGore;
  String? get blogType => _fields.blogType;
  String? get forwardedPostId => _fields.forwardedPostId;
  String? get contentType => _fields.contentType;

  @override
  JsonObject toJson() => mergeJson(_fields.toJson());
}

/// Generic model for a user profile or user-list entry.
class User extends ApiObject {
  String? get honour => string('honour');
  int? get experience => integer('experience');

  /// Creates a user model.
  User(super.json, {super.parsingMode = JsonParsingMode.lenient})
    : _fields = _UserFields.fromJson(json, parsingMode: parsingMode);

  final _UserFields _fields;

  String? get id => _fields.id;
  String? get username => _fields.username;
  MarkdownText? get markdownUsername => markdown('username');
  String? get avatarUrl => _fields.avatarUrl;
  String? get intro => string('intro');
  String? get lastMessage => string('last_message');
  MarkdownText? get markdownLastMessage => markdown('last_message');
  String? get lastTime => string('last_time');
  int? get newMessageCount => integer('new_message_num');

  @override
  JsonObject toJson() => mergeJson(_fields.toJson());
}

/// A private-conversation inbox notification.
class CommentReplyNotification extends _ObservedApiObject {
  CommentReplyNotification(
    super.json, {
    super.parsingMode = JsonParsingMode.lenient,
  }) : super(
         strings: const {
           'sender_username',
           'sender_avatar_url',
           'content_title',
           'content',
         },
         integers: const {
           'rid',
           'sender_uid',
           'time',
           'content_type',
           'content_id',
           'source_comment_id',
           'kind',
           'is_read',
         },
       );

  String? get id => string('rid');
  String? get senderId => string('sender_uid');
  String? get senderName => string('sender_username');
  String? get senderAvatarUrl => string('sender_avatar_url');
  num? get time => number('time');
  bool? get isRead => boolean('is_read');
  int? get contentType => integer('content_type');
  String? get contentId => string('content_id');
  String? get contentTitle => string('content_title');
  String? get sourceCommentId => string('source_comment_id');
  MarkdownText? get markdownBody => markdown('content');
  int? get replyKind => integer('kind');
}

/// An @mention inbox notification.
class MentionNotification extends _ObservedApiObject {
  MentionNotification(super.json, {super.parsingMode = JsonParsingMode.lenient})
    : super(
        strings: const {
          'sender_username',
          'sender_avatar_url',
          'content_title',
          'excerpt',
          'content',
        },
        integers: const {
          'mid',
          'sender_uid',
          'time',
          'content_type',
          'content_id',
          'source_comment_id',
          'context_type',
          'is_read',
        },
      );

  String? get id => string('mid');
  String? get senderId => string('sender_uid');
  String? get senderName => string('sender_username');
  String? get senderAvatarUrl => string('sender_avatar_url');
  num? get time => number('time');
  bool? get isRead => boolean('is_read');
  int? get contentType => integer('content_type');
  String? get contentId => string('content_id');
  String? get contentTitle => string('content_title');
  String? get sourceCommentId => string('source_comment_id');
  MarkdownText? get markdownBody => markdown('excerpt') ?? markdown('content');
  int? get contextType => integer('context_type');
}

/// A message returned by the OTTOchat room-history endpoint.
class ChatMessage extends _ObservedApiObject {
  ChatMessage(super.json, {super.parsingMode = JsonParsingMode.lenient})
    : super(
        strings: const {'room', 'username', 'content', 'created_at'},
        integers: const {'id', 'uid'},
        objects: const {'reply'},
      );

  String? get id => string('id');
  String? get room => string('room');
  String? get userId => string('uid');
  String? get username => string('username');
  MarkdownText? get markdownContent => markdown('content');
  String? get createdAt => string('created_at');
  JsonObject? get reply => object('reply');
}

/// A user's OTTOchat block-list entry.
class ChatBlock extends _ObservedApiObject {
  ChatBlock(super.json, {super.parsingMode = JsonParsingMode.lenient})
    : super(strings: const {'username', 'created_at'}, integers: const {'uid'});

  String? get userId => string('uid');
  String? get username => string('username');
  String? get createdAt => string('created_at');
}

/// A video record returned in a collection.
class CollectionVideo extends _ObservedApiObject {
  CollectionVideo(super.json, {super.parsingMode = JsonParsingMode.lenient})
    : super(
        strings: const {'username', 'avatar_url', 'title', 'cover_url', 'time'},
        integers: const {
          'vid',
          'uid',
          'collection_sort_order',
          'like_count',
          'favorite_count',
          'view_count',
        },
      );

  String? get id => string('vid');
  String? get userId => string('uid');
  String? get username => string('username');
  String? get avatarUrl => string('avatar_url');
  String? get title => string('title');
  MarkdownText? get markdownTitle => markdown('title');
  String? get coverUrl => string('cover_url');
  String? get time => string('time');
  int? get collectionSortOrder => integer('collection_sort_order');
  int? get likeCount => integer('like_count');
  int? get favoriteCount => integer('favorite_count');
  int? get viewCount => integer('view_count');
}

/// A blog record returned in a collection.
class CollectionBlog extends _ObservedApiObject {
  CollectionBlog(super.json, {super.parsingMode = JsonParsingMode.lenient})
    : super(
        strings: const {'username', 'avatar_url', 'title', 'content', 'time'},
        integers: const {
          'bid',
          'uid',
          'collection_sort_order',
          'attached_vid',
          'blog_type',
          'forward_bid',
          'like_count',
          'favorite_count',
          'comment_count',
          'view_count',
        },
        lists: const {'thumbnails'},
      );

  String? get id => string('bid');
  String? get userId => string('uid');
  String? get username => string('username');
  String? get avatarUrl => string('avatar_url');
  String? get title => string('title');
  MarkdownText? get markdownTitle => markdown('title');
  String? get content => string('content');
  MarkdownText? get markdownContent => markdown('content');
  String? get time => string('time');
  int? get collectionSortOrder => integer('collection_sort_order');
  int? get attachedVideoId => integer('attached_vid');
  int? get blogType => integer('blog_type');
  int? get forwardedBlogId => integer('forward_bid');
  List<String> get thumbnails =>
      (list('thumbnails') ?? const []).whereType<String>().toList();
  int? get likeCount => integer('like_count');
  int? get favoriteCount => integer('favorite_count');
  int? get commentCount => integer('comment_count');
  int? get viewCount => integer('view_count');
}

/// The collection assigned to a video or blog and its associated records.
class CollectionDetail extends ApiObject {
  CollectionDetail(
    super.json, {
    required this.type,
    super.parsingMode = JsonParsingMode.lenient,
  });

  final String type;

  String? get collection => string('collection');

  List<ApiObject> get items {
    final key = type == 'videos' ? 'video_list' : 'blog_list';
    return (list(key) ?? const [])
        .whereType<Map>()
        .map((item) {
          final itemJson = asJsonObject(item);
          return type == 'videos'
              ? CollectionVideo(itemJson, parsingMode: parsingMode)
              : CollectionBlog(itemJson, parsingMode: parsingMode);
        })
        .toList(growable: false);
  }

  List<CollectionVideo> get videos =>
      type == 'videos' ? items.cast<CollectionVideo>() : const [];

  List<CollectionBlog> get blogs =>
      type == 'blogs' ? items.cast<CollectionBlog>() : const [];
}

/// The pinned room notice returned alongside OTTOchat history.
class ChatAnnouncement extends _ObservedApiObject {
  ChatAnnouncement(super.json, {super.parsingMode = JsonParsingMode.lenient})
    : super(
        strings: const {'room', 'content', 'updated_at'},
        integers: const {'updated_by'},
        booleans: const {'pinned'},
      );

  String? get room => string('room');
  MarkdownText? get markdownContent => markdown('content');
  bool? get pinned => boolean('pinned');
  String? get updatedAt => string('updated_at');
  String? get updatedBy => string('updated_by');
}

/// A chat history response with its room and pinned notice metadata.
class ChatRoomHistory extends ApiObject {
  ChatRoomHistory(
    JsonObject json, {
    JsonParsingMode parsingMode = JsonParsingMode.lenient,
  }) : super(json, parsingMode: parsingMode) {
    if (parsingMode != JsonParsingMode.strict) return;
    if (json['room'] is! String) {
      throw const FormatException('Expected "room" to be a string.');
    }
    if (json['message_list'] is! List) {
      throw const FormatException('Expected "message_list" to be a list.');
    }
    if ((json['message_list'] as List).any((item) => item is! Map)) {
      throw const FormatException(
        'Expected every room message to be an object.',
      );
    }
    final announcement = json['pinned_announcement'];
    if (announcement != null && announcement is! Map) {
      throw const FormatException(
        'Expected "pinned_announcement" to be an object or null.',
      );
    }
  }

  String? get room => string('room');
  ChatAnnouncement? get pinnedAnnouncement {
    final value = object('pinned_announcement');
    return value == null
        ? null
        : ChatAnnouncement(value, parsingMode: parsingMode);
  }

  List<ChatMessage> get messages => (list('message_list') ?? const [])
      .whereType<Map>()
      .map(
        (message) =>
            ChatMessage(asJsonObject(message), parsingMode: parsingMode),
      )
      .toList(growable: false);
}

/// A single-file signed upload response.
class PresignedUpload extends _ObservedApiObject {
  PresignedUpload(super.json, {super.parsingMode = JsonParsingMode.lenient})
    : super(
        strings: const {'url', 'file_name', 'path'},
        integers: const {'max_file_size', 'video_index', 'media_index'},
      );

  String? get url => string('url');
  String? get fileName => string('file_name');
  String? get path => string('path');
  int? get maxFileSize => integer('max_file_size');
  int? get videoIndex => integer('video_index');
  int? get mediaIndex => integer('media_index');
}

/// One signed part in a multipart upload response.
class PresignedUploadPart extends _ObservedApiObject {
  PresignedUploadPart(super.json, {super.parsingMode = JsonParsingMode.lenient})
    : super(strings: const {'url'}, integers: const {'part_number'});

  int? get partNumber => integer('part_number');
  String? get url => string('url');
}

/// A multipart signed-upload response.
class MultipartPresignedUpload extends _ObservedApiObject {
  MultipartPresignedUpload(
    super.json, {
    super.parsingMode = JsonParsingMode.lenient,
  }) : super(
         strings: const {'upload_id', 'file_name', 'path'},
         integers: const {
           'video_index',
           'media_index',
           'max_file_size',
           'part_count',
           'min_part_size',
         },
         lists: const {'parts'},
       );

  String? get uploadId => string('upload_id');
  String? get fileName => string('file_name');
  String? get path => string('path');
  int? get videoIndex => integer('video_index');
  int? get mediaIndex => integer('media_index');
  int? get maxFileSize => integer('max_file_size');
  int? get partCount => integer('part_count');
  int? get minPartSize => integer('min_part_size');
  List<PresignedUploadPart> get parts {
    final rawParts = list('parts') ?? const [];
    if (parsingMode == JsonParsingMode.strict &&
        rawParts.any((part) => part is! Map)) {
      throw const FormatException(
        'Expected every upload part to be an object.',
      );
    }
    return rawParts
        .whereType<Map>()
        .map(
          (part) =>
              PresignedUploadPart(asJsonObject(part), parsingMode: parsingMode),
        )
        .toList(growable: false);
  }
}

/// A moderation audit-log item.
class ModerationLog extends _ObservedApiObject {
  ModerationLog(super.json, {super.parsingMode = JsonParsingMode.lenient})
    : super(
        strings: const {'audit_type', 'reject_reason', 'created_at'},
        integers: const {
          'log_id',
          'action',
          'is_decisive',
          'is_read',
          'is_unread',
        },
        objects: const {'target_detail'},
      );

  int? get id => integer('log_id');
  String? get auditType => string('audit_type');
  int? get action => integer('action');
  int? get isDecisive => integer('is_decisive');
  int? get isRead => integer('is_read');
  int? get isUnread => integer('is_unread');
  String? get rejectReason => string('reject_reason');
  String? get targetId => string('target_id');
  JsonObject? get targetDetail => object('target_detail');
  String? get createdAt => string('created_at');
}

/// A moderation queue record with fields shared across supported queue kinds.
class ModerationQueueItem extends _ObservedApiObject {
  ModerationQueueItem(super.json, {super.parsingMode = JsonParsingMode.lenient})
    : super(
        strings: const {
          'username',
          'title',
          'content',
          'intro',
          'report_reason',
        },
        integers: const {
          'vid',
          'bid',
          'sid',
          'danmaku_id',
          'vcid',
          'bcid',
          'scid',
          'uid',
          'has_voted',
        },
      );

  String? get id =>
      string('vid') ??
      string('bid') ??
      string('sid') ??
      string('danmaku_id') ??
      string('vcid') ??
      string('bcid') ??
      string('scid');
  String? get userId => string('uid');
  String? get username => string('username');
  String? get title => string('title');
  MarkdownText? get markdownContent => markdown('content') ?? markdown('intro');
  String? get reportReason => string('report_reason');
  bool? get hasVoted => boolean('has_voted');
}

/// Login response containing account identity and token fields.
class LoginResult extends ApiObject {
  /// Creates a login response model.
  LoginResult(super.json, {super.parsingMode = JsonParsingMode.lenient})
    : _fields = _LoginResultFields.fromJson(json, parsingMode: parsingMode);

  final _LoginResultFields _fields;

  String? get userId => _fields.userId;
  String? get token => _fields.token;
  String? get email => _fields.email;
  String? get avatarUrl => _fields.avatarUrl;
  String? get coverUrl => _fields.coverUrl;

  @override
  JsonObject toJson() => mergeJson(_fields.toJson());
}

/// Login response for the OTTOhub live site.
class LiveLoginResult extends ApiObject {
  /// Creates a live-site login response model.
  LiveLoginResult(super.json, {super.parsingMode = JsonParsingMode.lenient})
    : _fields = _LiveLoginFields.fromJson(json, parsingMode: parsingMode);

  final _LiveLoginFields _fields;

  /// Bearer token used by the live-site API.
  String? get token => _fields.token;

  /// Account object returned during login.
  ApiObject? get user {
    final value = json['user'];
    return value is Map
        ? ApiObject(asJsonObject(value), parsingMode: parsingMode)
        : null;
  }

  @override
  JsonObject toJson() => mergeJson(_fields.toJson());
}

/// Live room returned by the public live-list API.
class LiveStream extends ApiObject {
  /// Creates a live-room model.
  LiveStream(super.json, {super.parsingMode = JsonParsingMode.lenient})
    : _fields = _LiveStreamFields.fromJson(json, parsingMode: parsingMode);

  final _LiveStreamFields _fields;

  String? get id => _fields.id;
  String? get title => _fields.title;
  MarkdownText? get markdownTitle => markdown('title');
  String? get coverUrl => _fields.coverUrl;
  String? get intro => _fields.intro;
  MarkdownText? get markdownIntro => markdown('intro');
  int? get visibility => _fields.visibility;
  int? get isGore => _fields.isGore;
  String? get sectionId => string('section_id');
  String? get postId => string('bid');
  String? get ownerId => string('owner_uid');
  String? get ownerName => _fields.ownerName;
  MarkdownText? get markdownOwnerName => markdown('owner_name');
  String? get avatarUrl => _fields.avatarUrl;
  String? get createdAt => string('created_at');
  String? get startedAt => string('started_at');
  String? get lastStartedAt => string('last_started_at');
  bool? get online => _fields.online;
  int? get viewers => _fields.viewers;
  int? get liveSource => _fields.liveSource;
  String? get biliRoomId => string('bili_room_id');
  String? get biliPlayUrl => string('bili_play_url');
  String? get streamUrl => _fields.streamUrl;
  String? get hlsUrl => _fields.hlsUrl;
  List<Object?>? get tags => _fields.tags;
  bool? get followed => boolean('followed');

  @override
  JsonObject toJson() => mergeJson(_fields.toJson());
}

/// A playback line advertised by the live site.
class LivePlayLine extends ApiObject {
  /// Creates a playback-line model.
  LivePlayLine(super.json, {super.parsingMode = JsonParsingMode.lenient})
    : _fields = _LivePlayLineFields.fromJson(json, parsingMode: parsingMode);

  final _LivePlayLineFields _fields;

  String? get name => _fields.name;
  String? get baseUrl => _fields.baseUrl;

  @override
  JsonObject toJson() => mergeJson(_fields.toJson());
}

/// Authenticated account, room, and live-state response from `/api/auth/me`.
class LiveAccountState extends ApiObject {
  /// Creates a live account-state model.
  LiveAccountState(super.json, {super.parsingMode = JsonParsingMode.lenient});

  ApiObject? get user => _nestedObject('user');
  ApiObject? get room => _nestedObject('room');
  ApiObject? get liveState => _nestedObject('live_state');

  ApiObject? _nestedObject(String key) {
    final value = json[key];
    return value is Map
        ? ApiObject(asJsonObject(value), parsingMode: parsingMode)
        : null;
  }
}

/// Public live-site settings response, retaining unmodeled settings.
class LiveSiteSettings extends ApiObject {
  /// Creates a live-site settings response.
  LiveSiteSettings(super.json, {super.parsingMode = JsonParsingMode.lenient});

  ApiObject? get settings {
    final value = json['settings'];
    return value is Map
        ? ApiObject(asJsonObject(value), parsingMode: parsingMode)
        : null;
  }

  MarkdownText? get announcement => settings?.markdown('announcement');
  MarkdownText? get announcementTitle =>
      settings?.markdown('announcement_title');
}

/// Current-account profile response.
class Profile extends ApiObject {
  /// Creates a profile model.
  Profile(super.json, {super.parsingMode = JsonParsingMode.lenient})
    : _fields = _ProfileFields.fromJson(json, parsingMode: parsingMode);

  final _ProfileFields _fields;

  String? get userId => _fields.userId;
  String? get username => _fields.username;
  String? get email => _fields.email;
  String? get intro => _fields.intro;
  MarkdownText? get markdownIntro => markdown('intro');
  String? get phone => _fields.phone;
  String? get qq => _fields.qq;
  String? get sex => _fields.sex;
  String? get createdAt => _fields.createdAt;
  String? get honour => _fields.honour;
  int? get experience => _fields.experience;
  bool? get isAdmin => _fields.isAdmin;
  int? get auditStatus => _fields.auditStatus;
  bool? get isAuditor {
    final status = _fields.auditStatus;
    return status == null ? null : status != 0;
  }

  bool? get showSeigaGore => _fields.showSeigaGore;
  bool? get allowPasswordLogin => _fields.allowPasswordLogin;

  @override
  JsonObject toJson() => mergeJson(_fields.toJson());
}

/// Generic model for a static-image record.
class Seiga extends ApiObject {
  /// Creates a static-image model.
  Seiga(super.json, {super.parsingMode = JsonParsingMode.lenient})
    : _fields = _SeigaFields.fromJson(json, parsingMode: parsingMode);

  final _SeigaFields _fields;

  int? get id => _fields.id;
  String? get title => _fields.title;
  MarkdownText? get markdownTitle => markdown('title');
  String? get coverUrl => _fields.coverUrl;
  int? get pageCount => _fields.pageCount;

  @override
  JsonObject toJson() => mergeJson(_fields.toJson());
}

/// Generic model for a media-library record.
class Media extends ApiObject {
  /// Creates a media model.
  Media(super.json, {super.parsingMode = JsonParsingMode.lenient})
    : _fields = _MediaFields.fromJson(json, parsingMode: parsingMode);

  final _MediaFields _fields;

  String? get id => _fields.id;
  String? get title => _fields.title;
  MarkdownText? get markdownTitle => markdown('title');
  String? get extension => _fields.extension;
  String? get coverUrl => _fields.coverUrl;
  String? get userId => _fields.userId;
  String? get tag => _fields.tag;
  String? get originalSource => _fields.originalSource;
  String? get mediaType => _fields.mediaType;
  String? get copyrightType => _fields.copyrightType;
  int? get fileSize => _fields.fileSize;
  String? get createdAt => _fields.createdAt;
  String? get username => _fields.username;
  String? get avatarUrl => _fields.avatarUrl;
  String? get intro => _fields.intro;
  MarkdownText? get markdownIntro => markdown('intro');

  @override
  JsonObject toJson() => mergeJson(_fields.toJson());
}

/// A directory and file listing used by the media favorites view.
class MediaDirectoryListing extends ApiObject {
  /// Creates a media directory listing.
  MediaDirectoryListing(
    super.json, {
    super.parsingMode = JsonParsingMode.lenient,
  }) : _fields = _MediaDirectoryListingFields.fromJson(
         json,
         parsingMode: parsingMode,
       );

  final _MediaDirectoryListingFields _fields;

  String? get objectKey => _fields.objectKey;
  List<Object?>? get directories => _fields.directories;
  List<MediaFile>? get files {
    final values = json['files'];
    if (values is! List) return null;
    return values
        .whereType<Map>()
        .map(
          (entry) => MediaFile(asJsonObject(entry), parsingMode: parsingMode),
        )
        .toList(growable: false);
  }

  @override
  JsonObject toJson() => mergeJson(_fields.toJson());
}

/// A file returned by the media-directory listing endpoint.
class MediaFile extends ApiObject {
  /// Creates a media-file model.
  MediaFile(super.json, {super.parsingMode = JsonParsingMode.lenient})
    : _fields = _MediaFileFields.fromJson(json, parsingMode: parsingMode);

  final _MediaFileFields _fields;

  String? get mediaId => _fields.mediaId;
  String? get name => _fields.name;
  String? get extension => _fields.extension;
  int? get fileSize => _fields.fileSize;
  String? get createdAt => _fields.createdAt;
  String? get auditStatus => _fields.auditStatus;

  @override
  JsonObject toJson() => mergeJson(_fields.toJson());
}

/// Download or platform-release metadata returned by the download center.
class DownloadMetadata extends ApiObject {
  /// Creates the download metadata model.
  DownloadMetadata(super.json, {super.parsingMode = JsonParsingMode.lenient});

  DownloadRelease? get android => _release('android');
  DownloadRelease? get ios => _release('ios');
  DownloadRelease? get ottoMedia => _release('ottomedia');
  DownloadRelease? get seiga => _release('jinghua');

  DownloadRelease? _release(String key) {
    final value = object(key);
    return value == null
        ? null
        : DownloadRelease(value, parsingMode: parsingMode);
  }
}

/// Version and download details for one platform release.
class DownloadRelease extends ApiObject {
  /// Creates a download release model.
  DownloadRelease(super.json, {super.parsingMode = JsonParsingMode.lenient})
    : _fields = _DownloadReleaseFields.fromJson(json, parsingMode: parsingMode);

  final _DownloadReleaseFields _fields;

  String? get version => _fields.version;
  String? get url => _fields.url;
  int? get size => _fields.size;
  String? get forceMinVersion => _fields.forceMinVersion;
  String? get changelog => _fields.changelog;
  MarkdownText? get markdownChangelog => markdown('changelog');

  @override
  JsonObject toJson() => mergeJson(_fields.toJson());
}

/// Launch-screen artwork URLs returned by the site API.
class LaunchScreen extends ApiObject {
  /// Creates a launch-screen model.
  LaunchScreen(super.json, {super.parsingMode = JsonParsingMode.lenient});

  String? get url => string('launch_screen_url');
  String? get darkUrl => string('dark_launch_screen_url');
}

/// Generic model for a channel.
class Channel extends ApiObject {
  /// Creates a channel model.
  Channel(super.json, {super.parsingMode = JsonParsingMode.lenient})
    : _fields = _ChannelFields.fromJson(json, parsingMode: parsingMode);

  final _ChannelFields _fields;

  String? get id => _fields.id;
  String? get name => _fields.name;
  MarkdownText? get markdownName => markdown('channel_name');
  String? get ownerId => _fields.ownerId;

  @override
  JsonObject toJson() => mergeJson(_fields.toJson());
}

/// A section configured within a channel.
class ChannelSection extends ApiObject {
  /// Creates a channel section model.
  ChannelSection(super.json, {super.parsingMode = JsonParsingMode.lenient})
    : _fields = _ChannelSectionFields.fromJson(json, parsingMode: parsingMode);

  final _ChannelSectionFields _fields;

  String? get id => _fields.id;
  String? get name => _fields.name;
  String? get description => _fields.description;
  MarkdownText? get markdownDescription => markdown('description');
  String? get iconUrl => _fields.iconUrl;
  int? get sortOrder => _fields.sortOrder;

  @override
  JsonObject toJson() => mergeJson(_fields.toJson());
}

/// A channel membership record.
class ChannelMember extends ApiObject {
  /// Creates a channel member model.
  ChannelMember(super.json, {super.parsingMode = JsonParsingMode.lenient})
    : _fields = _ChannelMemberFields.fromJson(json, parsingMode: parsingMode);

  final _ChannelMemberFields _fields;

  String? get userId => _fields.userId;
  String? get username => _fields.username;
  String? get avatarUrl => _fields.avatarUrl;
  String? get role => _fields.role;
  String? get status => _fields.status;
  String? get joinedAt => _fields.joinedAt;

  @override
  JsonObject toJson() => mergeJson(_fields.toJson());
}

/// A channel announcement.
class ChannelNotice extends ApiObject {
  /// Creates a channel notice model.
  ChannelNotice(super.json, {super.parsingMode = JsonParsingMode.lenient})
    : _fields = _ChannelNoticeFields.fromJson(json, parsingMode: parsingMode);

  final _ChannelNoticeFields _fields;

  String? get id => _fields.id;
  String? get title => _fields.title;
  String? get content => _fields.content;
  MarkdownText? get markdownContent => markdown('content');
  int? get sortOrder => _fields.sortOrder;
  String? get createdAt => _fields.createdAt;

  @override
  JsonObject toJson() => mergeJson(_fields.toJson());
}

/// A content reference stored in a channel.
class ChannelContent extends ApiObject {
  /// Creates a channel content model.
  ChannelContent(super.json, {super.parsingMode = JsonParsingMode.lenient})
    : _fields = _ChannelContentFields.fromJson(json, parsingMode: parsingMode);

  final _ChannelContentFields _fields;

  String? get type => _fields.type;
  String? get contentId => _fields.contentId;
  String? get sectionId => _fields.sectionId;
  int? get sortOrder => _fields.sortOrder;
  String? get title => _fields.title;
  String? get coverUrl => _fields.coverUrl;

  @override
  JsonObject toJson() => mergeJson(_fields.toJson());
}

/// A content pin configured within a channel.
class ChannelPin extends ApiObject {
  /// Creates a channel pin model.
  ChannelPin(super.json, {super.parsingMode = JsonParsingMode.lenient})
    : _fields = _ChannelPinFields.fromJson(json, parsingMode: parsingMode);

  final _ChannelPinFields _fields;

  String? get type => _fields.type;
  String? get contentId => _fields.contentId;
  int? get sortOrder => _fields.sortOrder;
  String? get title => _fields.title;

  @override
  JsonObject toJson() => mergeJson(_fields.toJson());
}

/// A user on a channel's blacklist.
class ChannelBlacklistEntry extends ApiObject {
  /// Creates a blacklist entry model.
  ChannelBlacklistEntry(
    super.json, {
    super.parsingMode = JsonParsingMode.lenient,
  }) : _fields = _ChannelBlacklistFields.fromJson(
         json,
         parsingMode: parsingMode,
       );

  final _ChannelBlacklistFields _fields;

  String? get userId => _fields.userId;
  String? get username => _fields.username;
  String? get reason => _fields.reason;
  MarkdownText? get markdownReason => markdown('reason');
  bool? get reasonVisible => _fields.reasonVisible;

  @override
  JsonObject toJson() => mergeJson(_fields.toJson());
}

/// Generic model for a comment.
class Comment extends ApiObject {
  /// Creates a comment model.
  Comment(super.json, {super.parsingMode = JsonParsingMode.lenient})
    : _fields = _CommentFields.fromJson(json, parsingMode: parsingMode);

  final _CommentFields _fields;

  String? get content => _fields.content;
  MarkdownText? get markdownContent => markdown('content');
  String? get userId => _fields.userId;

  @override
  JsonObject toJson() => mergeJson(_fields.toJson());
}

/// Generic model for a danmaku entry.
class Danmaku extends ApiObject {
  /// Creates a danmaku model.
  Danmaku(super.json, {super.parsingMode = JsonParsingMode.lenient})
    : _fields = _DanmakuFields.fromJson(json, parsingMode: parsingMode);

  final _DanmakuFields _fields;

  String? get id => _fields.id;
  String? get text => _fields.text;
  num? get time => _fields.time;

  @override
  JsonObject toJson() => mergeJson(_fields.toJson());
}

@JsonSerializable(includeIfNull: false)
class _VideoFields {
  const _VideoFields({this.id, this.title, this.coverUrl, this.userId});

  @JsonKey(name: 'vid', fromJson: readApiString)
  final String? id;
  final String? title;
  @JsonKey(name: 'cover_url')
  final String? coverUrl;
  @JsonKey(name: 'uid', fromJson: readApiString)
  final String? userId;

  factory _VideoFields.fromJson(
    JsonObject json, {
    required JsonParsingMode parsingMode,
  }) => _$VideoFieldsFromJson(
    _prepareApiModelJson(
      json,
      parsingMode: parsingMode,
      stringFields: {'vid', 'title', 'cover_url', 'uid'},
    ),
  );

  JsonObject toJson() => _$VideoFieldsToJson(this);
}

@JsonSerializable(includeIfNull: false)
class _BlogFields {
  const _BlogFields({this.id, this.title, this.content, this.userId});

  @JsonKey(name: 'bid', fromJson: readApiString)
  final String? id;
  final String? title;
  final String? content;
  @JsonKey(name: 'uid', fromJson: readApiString)
  final String? userId;

  factory _BlogFields.fromJson(
    JsonObject json, {
    required JsonParsingMode parsingMode,
  }) => _$BlogFieldsFromJson(
    _prepareApiModelJson(
      json,
      parsingMode: parsingMode,
      stringFields: {'bid', 'title', 'content', 'uid'},
    ),
  );

  JsonObject toJson() => _$BlogFieldsToJson(this);
}

@JsonSerializable(includeIfNull: false)
class _PostFields {
  const _PostFields({
    this.id,
    this.userId,
    this.title,
    this.content,
    this.time,
    this.likeCount,
    this.favoriteCount,
    this.viewCount,
    this.username,
    this.avatarUrl,
    this.commentCount,
    this.attachedVideoId,
    this.isGore,
    this.blogType,
    this.forwardedPostId,
    this.contentType,
  });

  @JsonKey(name: 'bid', fromJson: readApiString)
  final String? id;
  @JsonKey(name: 'uid', fromJson: readApiString)
  final String? userId;
  final String? title;
  final String? content;
  final String? time;
  @JsonKey(name: 'like_count', fromJson: readApiInt)
  final int? likeCount;
  @JsonKey(name: 'favorite_count', fromJson: readApiInt)
  final int? favoriteCount;
  @JsonKey(name: 'view_count', fromJson: readApiInt)
  final int? viewCount;
  final String? username;
  @JsonKey(name: 'avatar_url')
  final String? avatarUrl;
  @JsonKey(name: 'comment_count', fromJson: readApiInt)
  final int? commentCount;
  @JsonKey(name: 'attached_vid', fromJson: readApiString)
  final String? attachedVideoId;
  @JsonKey(name: 'is_gore', fromJson: readApiInt)
  final int? isGore;
  @JsonKey(name: 'blog_type')
  final String? blogType;
  @JsonKey(name: 'forward_bid', fromJson: readApiString)
  final String? forwardedPostId;
  @JsonKey(name: 'content_type')
  final String? contentType;

  factory _PostFields.fromJson(
    JsonObject json, {
    required JsonParsingMode parsingMode,
  }) => _$PostFieldsFromJson(
    _prepareApiModelJson(
      json,
      parsingMode: parsingMode,
      stringFields: {
        'bid',
        'uid',
        'title',
        'content',
        'time',
        'username',
        'avatar_url',
        'attached_vid',
        'blog_type',
        'forward_bid',
        'content_type',
      },
      integerFields: {
        'like_count',
        'favorite_count',
        'view_count',
        'comment_count',
        'is_gore',
      },
    ),
  );

  JsonObject toJson() => _$PostFieldsToJson(this);
}

@JsonSerializable(includeIfNull: false)
class _UserFields {
  const _UserFields({this.id, this.username, this.avatarUrl});

  @JsonKey(name: 'uid', fromJson: readApiString)
  final String? id;
  final String? username;
  @JsonKey(name: 'avatar_url')
  final String? avatarUrl;

  factory _UserFields.fromJson(
    JsonObject json, {
    required JsonParsingMode parsingMode,
  }) => _$UserFieldsFromJson(
    _prepareApiModelJson(
      // The inbox supplies numeric UIDs while user search can supply strings.
      json['uid'] is int ? {...json, 'uid': json['uid'].toString()} : json,
      parsingMode: parsingMode,
      stringFields: {'uid', 'username', 'avatar_url'},
    ),
  );

  JsonObject toJson() => _$UserFieldsToJson(this);
}

@JsonSerializable(includeIfNull: false)
class _LoginResultFields {
  const _LoginResultFields({
    this.userId,
    this.token,
    this.email,
    this.avatarUrl,
    this.coverUrl,
  });

  @JsonKey(name: 'uid', fromJson: readApiString)
  final String? userId;
  final String? token;
  final String? email;
  @JsonKey(name: 'avatar_url')
  final String? avatarUrl;
  @JsonKey(name: 'cover_url')
  final String? coverUrl;

  factory _LoginResultFields.fromJson(
    JsonObject json, {
    required JsonParsingMode parsingMode,
  }) => _$LoginResultFieldsFromJson(
    _prepareApiModelJson(
      json,
      parsingMode: parsingMode,
      stringFields: {'uid', 'token', 'email', 'avatar_url', 'cover_url'},
    ),
  );

  JsonObject toJson() => _$LoginResultFieldsToJson(this);
}

@JsonSerializable(includeIfNull: false)
class _LiveLoginFields {
  const _LiveLoginFields({this.token});

  @JsonKey(name: 'session_token')
  final String? token;

  factory _LiveLoginFields.fromJson(
    JsonObject json, {
    required JsonParsingMode parsingMode,
  }) => _$LiveLoginFieldsFromJson(
    _prepareApiModelJson(
      json,
      parsingMode: parsingMode,
      stringFields: {'session_token'},
    ),
  );

  JsonObject toJson() => _$LiveLoginFieldsToJson(this);
}

@JsonSerializable(includeIfNull: false)
class _LiveStreamFields {
  const _LiveStreamFields({
    this.id,
    this.title,
    this.coverUrl,
    this.intro,
    this.visibility,
    this.isGore,
    this.ownerId,
    this.ownerName,
    this.avatarUrl,
    this.online,
    this.viewers,
    this.liveSource,
    this.streamUrl,
    this.hlsUrl,
    this.tags,
  });

  @JsonKey(name: 'uuid')
  final String? id;
  final String? title;
  @JsonKey(name: 'cover')
  final String? coverUrl;
  final String? intro;
  @JsonKey(fromJson: readApiInt)
  final int? visibility;
  @JsonKey(name: 'is_gore', fromJson: readApiInt)
  final int? isGore;
  @JsonKey(name: 'owner_uid', fromJson: readApiInt)
  final int? ownerId;
  @JsonKey(name: 'owner_name')
  final String? ownerName;
  @JsonKey(name: 'avatar')
  final String? avatarUrl;
  @JsonKey(fromJson: readApiBool)
  final bool? online;
  @JsonKey(fromJson: readApiInt)
  final int? viewers;
  @JsonKey(name: 'live_source', fromJson: readApiInt)
  final int? liveSource;
  @JsonKey(name: 'stream')
  final String? streamUrl;
  @JsonKey(name: 'hls')
  final String? hlsUrl;
  final List<Object?>? tags;

  factory _LiveStreamFields.fromJson(
    JsonObject json, {
    required JsonParsingMode parsingMode,
  }) => _$LiveStreamFieldsFromJson(
    _prepareApiModelJson(
      json,
      parsingMode: parsingMode,
      stringFields: {
        'uuid',
        'title',
        'cover',
        'intro',
        'owner_name',
        'avatar',
        'stream',
        'hls',
      },
      integerFields: {
        'visibility',
        'is_gore',
        'owner_uid',
        'viewers',
        'live_source',
      },
      boolFields: {'online'},
      listFields: {'tags'},
    ),
  );

  JsonObject toJson() => _$LiveStreamFieldsToJson(this);
}

@JsonSerializable(includeIfNull: false)
class _LivePlayLineFields {
  const _LivePlayLineFields({this.name, this.baseUrl});

  final String? name;
  @JsonKey(name: 'base')
  final String? baseUrl;

  factory _LivePlayLineFields.fromJson(
    JsonObject json, {
    required JsonParsingMode parsingMode,
  }) => _$LivePlayLineFieldsFromJson(
    _prepareApiModelJson(
      json,
      parsingMode: parsingMode,
      stringFields: {'name', 'base'},
    ),
  );

  JsonObject toJson() => _$LivePlayLineFieldsToJson(this);
}

@JsonSerializable(includeIfNull: false)
class _ProfileFields {
  const _ProfileFields({
    this.userId,
    this.username,
    this.email,
    this.intro,
    this.phone,
    this.qq,
    this.sex,
    this.createdAt,
    this.honour,
    this.experience,
    this.isAdmin,
    this.auditStatus,
    this.showSeigaGore,
    this.allowPasswordLogin,
  });

  @JsonKey(name: 'uid', fromJson: readApiString)
  final String? userId;
  final String? username;
  final String? email;
  final String? intro;
  final String? phone;
  final String? qq;
  final String? sex;
  @JsonKey(name: 'time')
  final String? createdAt;
  final String? honour;
  @JsonKey(fromJson: readApiInt)
  final int? experience;
  @JsonKey(name: 'is_admin', fromJson: readApiBool)
  final bool? isAdmin;
  @JsonKey(name: 'is_audit', fromJson: readApiInt)
  final int? auditStatus;
  @JsonKey(name: 'show_seiga_gore', fromJson: readApiBool)
  final bool? showSeigaGore;
  @JsonKey(name: 'allow_password_login', fromJson: readApiBool)
  final bool? allowPasswordLogin;

  factory _ProfileFields.fromJson(
    JsonObject json, {
    required JsonParsingMode parsingMode,
  }) => _$ProfileFieldsFromJson(
    _prepareApiModelJson(
      json,
      parsingMode: parsingMode,
      stringFields: {
        'uid',
        'username',
        'email',
        'intro',
        'phone',
        'qq',
        'sex',
        'time',
        'honour',
      },
      boolFields: {'is_admin', 'show_seiga_gore', 'allow_password_login'},
      integerFields: {'experience', 'is_audit'},
    ),
  );

  JsonObject toJson() => _$ProfileFieldsToJson(this);
}

@JsonSerializable(includeIfNull: false)
class _SeigaFields {
  const _SeigaFields({this.id, this.title, this.coverUrl, this.pageCount});

  @JsonKey(name: 'sid', fromJson: readApiInt)
  final int? id;
  final String? title;
  @JsonKey(name: 'cover_url')
  final String? coverUrl;
  @JsonKey(name: 'page_count', fromJson: readApiInt)
  final int? pageCount;

  factory _SeigaFields.fromJson(
    JsonObject json, {
    required JsonParsingMode parsingMode,
  }) => _$SeigaFieldsFromJson(
    _prepareApiModelJson(
      json,
      parsingMode: parsingMode,
      integerFields: {'sid', 'page_count'},
      stringFields: {'title', 'cover_url'},
    ),
  );

  JsonObject toJson() => _$SeigaFieldsToJson(this);
}

@JsonSerializable(includeIfNull: false)
class _MediaFields {
  const _MediaFields({
    this.id,
    this.title,
    this.extension,
    this.coverUrl,
    this.userId,
    this.tag,
    this.originalSource,
    this.mediaType,
    this.copyrightType,
    this.fileSize,
    this.createdAt,
    this.username,
    this.avatarUrl,
    this.intro,
  });

  @JsonKey(name: 'media_id', fromJson: readApiString)
  final String? id;
  final String? title;
  final String? extension;
  @JsonKey(name: 'cover_url')
  final String? coverUrl;
  @JsonKey(name: 'uid', fromJson: readApiString)
  final String? userId;
  final String? tag;
  @JsonKey(name: 'original_source')
  final String? originalSource;
  @JsonKey(name: 'media_type')
  final String? mediaType;
  @JsonKey(name: 'copyright_type')
  final String? copyrightType;
  @JsonKey(name: 'file_size', fromJson: readApiInt)
  final int? fileSize;
  @JsonKey(name: 'created_at')
  final String? createdAt;
  final String? username;
  @JsonKey(name: 'avatar_url')
  final String? avatarUrl;
  final String? intro;

  factory _MediaFields.fromJson(
    JsonObject json, {
    required JsonParsingMode parsingMode,
  }) => _$MediaFieldsFromJson(
    _prepareApiModelJson(
      json,
      parsingMode: parsingMode,
      stringFields: {
        'media_id',
        'title',
        'extension',
        'cover_url',
        'uid',
        'tag',
        'original_source',
        'media_type',
        'copyright_type',
        'created_at',
        'username',
        'avatar_url',
        'intro',
      },
      integerFields: {'file_size'},
    ),
  );

  JsonObject toJson() => _$MediaFieldsToJson(this);
}

@JsonSerializable(includeIfNull: false)
class _MediaDirectoryListingFields {
  const _MediaDirectoryListingFields({
    this.objectKey,
    this.directories,
    this.files,
  });

  @JsonKey(name: 'object_key')
  final String? objectKey;
  final List<Object?>? directories;
  final List<Object?>? files;

  factory _MediaDirectoryListingFields.fromJson(
    JsonObject json, {
    required JsonParsingMode parsingMode,
  }) => _$MediaDirectoryListingFieldsFromJson(
    _prepareApiModelJson(
      json,
      parsingMode: parsingMode,
      stringFields: {'object_key'},
      listFields: {'directories', 'files'},
    ),
  );

  JsonObject toJson() => _$MediaDirectoryListingFieldsToJson(this);
}

@JsonSerializable(includeIfNull: false)
class _MediaFileFields {
  const _MediaFileFields({
    this.mediaId,
    this.name,
    this.extension,
    this.fileSize,
    this.createdAt,
    this.auditStatus,
  });

  @JsonKey(name: 'media_id', fromJson: readApiString)
  final String? mediaId;
  final String? name;
  final String? extension;
  @JsonKey(name: 'file_size', fromJson: readApiInt)
  final int? fileSize;
  @JsonKey(name: 'created_at')
  final String? createdAt;
  @JsonKey(name: 'audit_status')
  final String? auditStatus;

  factory _MediaFileFields.fromJson(
    JsonObject json, {
    required JsonParsingMode parsingMode,
  }) => _$MediaFileFieldsFromJson(
    _prepareApiModelJson(
      json,
      parsingMode: parsingMode,
      stringFields: {
        'media_id',
        'name',
        'extension',
        'created_at',
        'audit_status',
      },
      integerFields: {'file_size'},
    ),
  );

  JsonObject toJson() => _$MediaFileFieldsToJson(this);
}

@JsonSerializable(includeIfNull: false)
class _DownloadReleaseFields {
  const _DownloadReleaseFields({
    this.version,
    this.url,
    this.size,
    this.forceMinVersion,
    this.changelog,
  });

  final String? version;
  final String? url;
  @JsonKey(fromJson: readApiInt)
  final int? size;
  @JsonKey(name: 'forceMinVersion')
  final String? forceMinVersion;
  final String? changelog;

  factory _DownloadReleaseFields.fromJson(
    JsonObject json, {
    required JsonParsingMode parsingMode,
  }) => _$DownloadReleaseFieldsFromJson(
    _prepareApiModelJson(
      json,
      parsingMode: parsingMode,
      stringFields: {'version', 'url', 'forceMinVersion', 'changelog'},
      integerFields: {'size'},
    ),
  );

  JsonObject toJson() => _$DownloadReleaseFieldsToJson(this);
}

@JsonSerializable(includeIfNull: false)
class _ChannelFields {
  const _ChannelFields({this.id, this.name, this.ownerId});

  @JsonKey(name: 'channel_id', fromJson: readApiString)
  final String? id;
  @JsonKey(name: 'channel_name')
  final String? name;
  @JsonKey(name: 'owner_uid', fromJson: readApiString)
  final String? ownerId;

  factory _ChannelFields.fromJson(
    JsonObject json, {
    required JsonParsingMode parsingMode,
  }) => _$ChannelFieldsFromJson(
    _prepareApiModelJson(
      json,
      parsingMode: parsingMode,
      stringFields: {'channel_id', 'channel_name', 'owner_uid'},
    ),
  );

  JsonObject toJson() => _$ChannelFieldsToJson(this);
}

@JsonSerializable(includeIfNull: false)
class _ChannelSectionFields {
  const _ChannelSectionFields({
    this.id,
    this.name,
    this.description,
    this.iconUrl,
    this.sortOrder,
  });

  @JsonKey(name: 'section_id', fromJson: readApiString)
  final String? id;
  @JsonKey(name: 'section_name')
  final String? name;
  final String? description;
  @JsonKey(name: 'icon_url')
  final String? iconUrl;
  @JsonKey(name: 'sort_order', fromJson: readApiInt)
  final int? sortOrder;

  factory _ChannelSectionFields.fromJson(
    JsonObject json, {
    required JsonParsingMode parsingMode,
  }) => _$ChannelSectionFieldsFromJson(
    _prepareApiModelJson(
      json,
      parsingMode: parsingMode,
      stringFields: {'section_id', 'section_name', 'description', 'icon_url'},
      integerFields: {'sort_order'},
    ),
  );

  JsonObject toJson() => _$ChannelSectionFieldsToJson(this);
}

@JsonSerializable(includeIfNull: false)
class _ChannelMemberFields {
  const _ChannelMemberFields({
    this.userId,
    this.username,
    this.avatarUrl,
    this.role,
    this.status,
    this.joinedAt,
  });

  @JsonKey(name: 'uid', fromJson: readApiString)
  final String? userId;
  final String? username;
  @JsonKey(name: 'avatar_url')
  final String? avatarUrl;
  final String? role;
  final String? status;
  @JsonKey(name: 'created_at')
  final String? joinedAt;

  factory _ChannelMemberFields.fromJson(
    JsonObject json, {
    required JsonParsingMode parsingMode,
  }) => _$ChannelMemberFieldsFromJson(
    _prepareApiModelJson(
      json,
      parsingMode: parsingMode,
      stringFields: {
        'uid',
        'username',
        'avatar_url',
        'role',
        'status',
        'created_at',
      },
    ),
  );

  JsonObject toJson() => _$ChannelMemberFieldsToJson(this);
}

@JsonSerializable(includeIfNull: false)
class _ChannelNoticeFields {
  const _ChannelNoticeFields({
    this.id,
    this.title,
    this.content,
    this.sortOrder,
    this.createdAt,
  });

  @JsonKey(name: 'notice_id', fromJson: readApiString)
  final String? id;
  final String? title;
  final String? content;
  @JsonKey(name: 'sort_order', fromJson: readApiInt)
  final int? sortOrder;
  @JsonKey(name: 'created_at')
  final String? createdAt;

  factory _ChannelNoticeFields.fromJson(
    JsonObject json, {
    required JsonParsingMode parsingMode,
  }) => _$ChannelNoticeFieldsFromJson(
    _prepareApiModelJson(
      json,
      parsingMode: parsingMode,
      stringFields: {'notice_id', 'title', 'content', 'created_at'},
      integerFields: {'sort_order'},
    ),
  );

  JsonObject toJson() => _$ChannelNoticeFieldsToJson(this);
}

@JsonSerializable(includeIfNull: false)
class _ChannelContentFields {
  const _ChannelContentFields({
    this.type,
    this.contentId,
    this.sectionId,
    this.sortOrder,
    this.title,
    this.coverUrl,
  });

  final String? type;
  @JsonKey(name: 'content_id', fromJson: readApiString)
  final String? contentId;
  @JsonKey(name: 'channel_section_id', fromJson: readApiString)
  final String? sectionId;
  @JsonKey(name: 'sort_order', fromJson: readApiInt)
  final int? sortOrder;
  final String? title;
  @JsonKey(name: 'cover_url')
  final String? coverUrl;

  factory _ChannelContentFields.fromJson(
    JsonObject json, {
    required JsonParsingMode parsingMode,
  }) => _$ChannelContentFieldsFromJson(
    _prepareApiModelJson(
      json,
      parsingMode: parsingMode,
      stringFields: {
        'type',
        'content_id',
        'channel_section_id',
        'title',
        'cover_url',
      },
      integerFields: {'sort_order'},
    ),
  );

  JsonObject toJson() => _$ChannelContentFieldsToJson(this);
}

@JsonSerializable(includeIfNull: false)
class _ChannelPinFields {
  const _ChannelPinFields({
    this.type,
    this.contentId,
    this.sortOrder,
    this.title,
  });

  final String? type;
  @JsonKey(name: 'content_id', fromJson: readApiString)
  final String? contentId;
  @JsonKey(name: 'sort_order', fromJson: readApiInt)
  final int? sortOrder;
  final String? title;

  factory _ChannelPinFields.fromJson(
    JsonObject json, {
    required JsonParsingMode parsingMode,
  }) => _$ChannelPinFieldsFromJson(
    _prepareApiModelJson(
      json,
      parsingMode: parsingMode,
      stringFields: {'type', 'content_id', 'title'},
      integerFields: {'sort_order'},
    ),
  );

  JsonObject toJson() => _$ChannelPinFieldsToJson(this);
}

@JsonSerializable(includeIfNull: false)
class _ChannelBlacklistFields {
  const _ChannelBlacklistFields({
    this.userId,
    this.username,
    this.reason,
    this.reasonVisible,
  });

  @JsonKey(name: 'uid', fromJson: readApiString)
  final String? userId;
  final String? username;
  final String? reason;
  @JsonKey(name: 'reason_visible', fromJson: readApiBool)
  final bool? reasonVisible;

  factory _ChannelBlacklistFields.fromJson(
    JsonObject json, {
    required JsonParsingMode parsingMode,
  }) => _$ChannelBlacklistFieldsFromJson(
    _prepareApiModelJson(
      json,
      parsingMode: parsingMode,
      stringFields: {'uid', 'username', 'reason'},
      boolFields: {'reason_visible'},
    ),
  );

  JsonObject toJson() => _$ChannelBlacklistFieldsToJson(this);
}

@JsonSerializable(includeIfNull: false)
class _CommentFields {
  const _CommentFields({this.content, this.userId});

  final String? content;
  @JsonKey(name: 'uid', fromJson: readApiString)
  final String? userId;

  factory _CommentFields.fromJson(
    JsonObject json, {
    required JsonParsingMode parsingMode,
  }) => _$CommentFieldsFromJson(
    _prepareApiModelJson(
      json,
      parsingMode: parsingMode,
      stringFields: {'content', 'uid'},
    ),
  );

  JsonObject toJson() => _$CommentFieldsToJson(this);
}

@JsonSerializable(includeIfNull: false)
class _DanmakuFields {
  const _DanmakuFields({this.id, this.text, this.time});

  @JsonKey(name: 'danmaku_id', fromJson: readApiString)
  final String? id;
  final String? text;
  @JsonKey(fromJson: readApiNum)
  final num? time;

  factory _DanmakuFields.fromJson(
    JsonObject json, {
    required JsonParsingMode parsingMode,
  }) => _$DanmakuFieldsFromJson(
    _prepareApiModelJson(
      json,
      parsingMode: parsingMode,
      stringFields: {'danmaku_id', 'text'},
      numberFields: {'time'},
    ),
  );

  JsonObject toJson() => _$DanmakuFieldsToJson(this);
}

/// A response envelope, preserving the original outer JSON shape.
class ApiResponse<T> {
  /// Creates a typed API response.
  const ApiResponse({
    required this.statusCode,
    required this.data,
    required this.raw,
    this.status,
    this.message,
  });

  /// HTTP status code.
  final int statusCode;

  /// API status string when present.
  final String? status;

  /// Response data, unwrapped from `data` when present.
  final T data;

  /// API message when present.
  final String? message;

  /// API message as Markdown when the response contains a string message.
  MarkdownText? get markdownMessage =>
      message == null ? null : MarkdownText(message!);

  /// Original response object.
  final JsonObject raw;
}

/// A list payload with optional API pagination metadata.
class ApiPage<T> {
  /// Creates a page.
  const ApiPage({
    required this.items,
    this.totalCount,
    this.pagination,
    this.hasMore,
    this.nextCursor,
    this.nextPage,
  });

  /// Page items.
  final List<T> items;

  /// Total result count when returned by the endpoint.
  final int? totalCount;

  /// Raw pagination metadata when returned by the endpoint.
  final JsonObject? pagination;

  /// Explicit continuation flag when returned by the endpoint.
  final bool? hasMore;

  /// Cursor for the next request when returned by the endpoint.
  final Object? nextCursor;

  /// One-based page number for the next request when returned by the endpoint.
  final int? nextPage;
}

/// Known profile fields that callers can update.
@JsonSerializable(includeIfNull: false, createFactory: false)
class ProfileUpdateRequest {
  /// Creates a profile update request.
  const ProfileUpdateRequest({
    this.username,
    this.email,
    this.phone,
    this.qq,
    this.intro,
    this.sex,
    this.honour,
    this.showSeigaGore,
    this.allowPasswordLogin,
  });

  final String? username;
  final String? email;
  final String? phone;
  final String? qq;
  @JsonKey(toJson: _markdownSource)
  final MarkdownText? intro;
  final String? sex;
  final String? honour;
  @JsonKey(name: 'show_seiga_gore')
  final bool? showSeigaGore;
  @JsonKey(name: 'allow_password_login')
  final bool? allowPasswordLogin;

  /// Encodes known profile fields using the API's JSON key names.
  JsonObject toJson() => _$ProfileUpdateRequestToJson(this);
}

/// Known fields used to create or update a channel section.
@JsonSerializable(includeIfNull: false, createFactory: false)
class ChannelSectionRequest {
  /// Creates a channel-section request.
  const ChannelSectionRequest({
    this.name,
    this.description,
    this.iconUrl,
    this.sortOrder,
  });

  @JsonKey(name: 'section_name')
  final String? name;
  @JsonKey(toJson: _markdownSource)
  final MarkdownText? description;
  @JsonKey(name: 'icon_url')
  final String? iconUrl;
  @JsonKey(name: 'sort_order')
  final int? sortOrder;

  /// Encodes section fields using the API's JSON key names.
  JsonObject toJson() => _$ChannelSectionRequestToJson(this);
}

/// Known fields that can be edited on a media-library record.
@JsonSerializable(includeIfNull: false, createFactory: false)
class MediaUpdateRequest {
  /// Creates a media update request.
  const MediaUpdateRequest({this.title, this.intro, this.tag, this.coverUrl});

  final String? title;
  @JsonKey(toJson: _markdownSource)
  final MarkdownText? intro;
  final String? tag;
  @JsonKey(name: 'cover_url')
  final String? coverUrl;

  /// Encodes media fields using the API's JSON key names.
  JsonObject toJson() => _$MediaUpdateRequestToJson(this);
}

String? _markdownSource(MarkdownText? value) => value?.source;
