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
  /// ZERO tier, starting at 0 experience points.
  zero('ZERO', 0),

  /// UNO tier, starting at 50 experience points.
  uno('UNO', 50),

  /// DUE tier, starting at 500 experience points.
  due('DUE', 500),

  /// TRE tier, starting at 1,000 experience points.
  tre('TRE', 1000),

  /// QUATTRO tier, starting at 3,000 experience points.
  quattro('QUATTRO', 3000),

  /// CINQUE tier, starting at 8,000 experience points.
  cinque('CINQUE', 8000),

  /// SEI tier, starting at 15,000 experience points.
  sei('SEI', 15000),

  /// SETTE tier, starting at 30,000 experience points.
  sette('SETTE', 30000),

  /// OTTO tier, starting at 80,000 experience points.
  otto('OTTO', 80000);

  const UserLevel(this.label, this.minimum);

  /// Display label used by OTTOhub.
  final String label;

  /// Minimum inclusive experience required for this tier.
  final int minimum;

  /// The next tier, or null at [UserLevel.otto].
  UserLevel? get next => index + 1 < values.length ? values[index + 1] : null;

  /// Finds the highest tier whose threshold is met by [experience].
  ///
  /// Values below zero resolve to [UserLevel.zero].
  static UserLevel fromExperience(int experience) => values.lastWhere(
    (tier) => tier.minimum <= experience,
    orElse: () => zero,
  );
}

/// Preserves response fields while offering typed accessors for known fields.
///
/// Nullable accessors can return null when the response omits a field. The
/// typed models use [parsingMode] to validate or normalize known fields.
/// Use [json] to inspect extra fields and [ApiResponse.raw] to inspect the
/// response before model decoding.
///
/// ```dart
/// final video = Video({
///   'vid': '42',
///   'title': '**A clip**',
///   'custom_tag': 'archive',
/// });
/// print(video.id);
/// print(video.markdownTitle?.source);
/// print(video.string('custom_tag'));
/// ```
class ApiObject {
  /// Experience tier derived from the `experience` field, or null if absent.
  UserLevel? get userLevel {
    final points = integer('experience');
    return points == null ? null : UserLevel.fromExperience(points);
  }

  /// Creates a model from a JSON object.
  ApiObject(JsonObject json, {this.parsingMode = JsonParsingMode.lenient})
    : json = UnmodifiableMapView(json);

  /// A read-only view of the decoded fields, including unknown keys.
  ///
  /// See [ApiResponse.raw] for the response before model decoding.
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

  /// Converts this model to a JSON map while preserving unknown keys.
  ///
  /// Models with generated serializers merge their known fields into the copy.
  JsonObject toJson() => Map<String, Object?>.from(json);

  /// Returns a JSON map combining [json] with [generatedFields].
  ///
  /// Generated values take precedence for matching keys.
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

  /// Video ID (`vid`) as a string.
  String? get id => _fields.id;

  /// Title returned by the API.
  String? get title => _fields.title;

  /// The title as Markdown source.
  MarkdownText? get markdownTitle => markdown('title');

  /// The description as Markdown source.
  MarkdownText? get markdownDescription => markdown('description');

  /// URL of the cover image.
  String? get coverUrl => _fields.coverUrl;

  /// Account ID of the video uploader.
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

  /// Blog ID (`bid`) as a string.
  String? get id => _fields.id;

  /// Title returned by the API.
  String? get title => _fields.title;

  /// The title as Markdown source.
  MarkdownText? get markdownTitle => markdown('title');

  /// Body text as returned by the API.
  String? get content => _fields.content;

  /// The body text as Markdown source.
  MarkdownText? get markdownContent => markdown('content');

  /// Account ID of the blog author.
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

  /// Mobile post ID (`bid`) as a string.
  String? get id => _fields.id;

  /// Account ID of the post author.
  String? get userId => _fields.userId;

  /// Title returned by the API.
  String? get title => _fields.title;

  /// The title as Markdown source.
  MarkdownText? get markdownTitle => markdown('title');

  /// Body text as returned by the API.
  String? get content => _fields.content;

  /// The body text as Markdown source.
  MarkdownText? get markdownContent => markdown('content');

  /// Post timestamp in the API's original format.
  String? get time => _fields.time;

  /// Number of likes.
  int? get likeCount => _fields.likeCount;

  /// Number of favorites.
  int? get favoriteCount => _fields.favoriteCount;

  /// Number of views.
  int? get viewCount => _fields.viewCount;

  /// The account's username.
  String? get username => _fields.username;

  /// URL of the user's avatar.
  String? get avatarUrl => _fields.avatarUrl;

  /// Number of comments.
  int? get commentCount => _fields.commentCount;

  /// ID of the attached video, when present.
  String? get attachedVideoId => _fields.attachedVideoId;

  /// Server-provided flag for graphic content.
  int? get isGore => _fields.isGore;

  /// The server's blog type value.
  String? get blogType => _fields.blogType;

  /// ID of the original post in a forwarded post.
  String? get forwardedPostId => _fields.forwardedPostId;

  /// The content type value supplied by the API.
  String? get contentType => _fields.contentType;

  @override
  JsonObject toJson() => mergeJson(_fields.toJson());
}

/// Generic model for a user profile or user-list entry.
class User extends ApiObject {
  /// The account's honour title, when present.
  String? get honour => string('honour');

  /// The account's experience points.
  int? get experience => integer('experience');

  /// Creates a user model.
  User(super.json, {super.parsingMode = JsonParsingMode.lenient})
    : _fields = _UserFields.fromJson(json, parsingMode: parsingMode);

  final _UserFields _fields;

  /// The account's user ID (`uid`) as a string.
  String? get id => _fields.id;

  /// The account's username.
  String? get username => _fields.username;

  /// The username as Markdown source.
  MarkdownText? get markdownUsername => markdown('username');

  /// URL of the user's avatar.
  String? get avatarUrl => _fields.avatarUrl;

  /// The introduction text as returned by the API.
  String? get intro => string('intro');

  /// The latest message text in the conversation.
  String? get lastMessage => string('last_message');

  /// The latest conversation message as Markdown source.
  MarkdownText? get markdownLastMessage => markdown('last_message');

  /// The latest message time in the conversation, in the API's format.
  String? get lastTime => string('last_time');

  /// Number of unread messages for this conversation.
  int? get newMessageCount => integer('new_message_num');

  @override
  JsonObject toJson() => mergeJson(_fields.toJson());
}

/// An inbox notification for a reply to one of the user's comments.
class CommentReplyNotification extends _ObservedApiObject {
  /// Creates a comment-reply notification from decoded JSON.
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

  /// Notification ID (`rid`) as a string.
  String? get id => string('rid');

  /// Account ID of the user who triggered the notification.
  String? get senderId => string('sender_uid');

  /// Username of the user who triggered the notification.
  String? get senderName => string('sender_username');

  /// URL of the sender's avatar.
  String? get senderAvatarUrl => string('sender_avatar_url');

  /// The notification time as a numeric API value.
  num? get time => number('time');

  /// Whether the notification has been read.
  bool? get isRead => boolean('is_read');

  /// The content type value supplied by the API.
  int? get contentType => integer('content_type');

  /// ID of the referenced content.
  String? get contentId => string('content_id');

  /// Title of the content referenced by the notification.
  String? get contentTitle => string('content_title');

  /// ID of the comment that triggered the notification, when present.
  String? get sourceCommentId => string('source_comment_id');

  /// The reply text as Markdown source.
  MarkdownText? get markdownBody => markdown('content');

  /// The server's reply kind code.
  int? get replyKind => integer('kind');
}

/// An @mention inbox notification.
class MentionNotification extends _ObservedApiObject {
  /// Creates a mention notification from decoded JSON.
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

  /// Notification ID (`mid`) as a string.
  String? get id => string('mid');

  /// Account ID of the user who triggered the notification.
  String? get senderId => string('sender_uid');

  /// Username of the user who triggered the notification.
  String? get senderName => string('sender_username');

  /// URL of the sender's avatar.
  String? get senderAvatarUrl => string('sender_avatar_url');

  /// The notification time as a numeric API value.
  num? get time => number('time');

  /// Whether the notification has been read.
  bool? get isRead => boolean('is_read');

  /// The content type value supplied by the API.
  int? get contentType => integer('content_type');

  /// ID of the referenced content.
  String? get contentId => string('content_id');

  /// Title of the content referenced by the notification.
  String? get contentTitle => string('content_title');

  /// ID of the comment that triggered the notification, when present.
  String? get sourceCommentId => string('source_comment_id');

  /// The mention excerpt as Markdown, falling back to the full body.
  MarkdownText? get markdownBody => markdown('excerpt') ?? markdown('content');

  /// The server's code for the context in which the mention appeared.
  int? get contextType => integer('context_type');
}

/// Following auto-reply configuration returned by the main site.
class FollowingAutoReply extends _ObservedApiObject {
  /// Website limit measured in UTF-16 code units, as in [String.length].
  static const maxLength = 222;

  /// Creates a following auto-reply configuration.
  FollowingAutoReply(super.json, {super.parsingMode = JsonParsingMode.lenient})
    : super(
        strings: const {'message'},
        integers: const {'enabled'},
        booleans: const {'configured'},
      );

  /// Whether an auto-reply has been configured.
  bool? get configured => boolean('configured');

  /// Whether the configured auto-reply is enabled.
  bool? get enabled => boolean('enabled');

  /// Auto-reply text, named `message` by the website API.
  String? get message => string('message');
}

/// A video staff invitation in the current account's inbox.
class StaffInvite extends _ObservedApiObject {
  /// Creates a staff invitation from decoded JSON.
  StaffInvite(super.json, {super.parsingMode = JsonParsingMode.lenient})
    : super(
        strings: const {
          'role',
          'invited_at',
          'video_title',
          'owner_username',
          'owner_avatar_url',
        },
        integers: const {'id', 'vid', 'owner_uid'},
      );

  /// Invitation identifier for accepting or rejecting the invitation.
  String? get id => string('id');

  /// Video identifier.
  String? get videoId => string('vid');

  /// Video title.
  String? get videoTitle => string('video_title');

  /// Proposed credit.
  String? get role => string('role');

  /// Invitation time in the API's original format.
  String? get invitedAt => string('invited_at');

  /// Video owner's account identifier.
  String? get ownerId => string('owner_uid');

  /// Video owner's display name.
  String? get ownerName => string('owner_username');

  /// Video owner's avatar.
  String? get ownerAvatarUrl => string('owner_avatar_url');
}

/// A message returned by the OTTOchat room-history endpoint.
class ChatMessage extends _ObservedApiObject {
  /// Creates a chat history message from decoded JSON.
  ChatMessage(super.json, {super.parsingMode = JsonParsingMode.lenient})
    : super(
        strings: const {'room', 'username', 'content', 'created_at'},
        integers: const {'id', 'uid'},
        objects: const {'reply'},
      );

  /// OTTOchat message ID.
  String? get id => string('id');

  /// OTTOchat room identifier.
  String? get room => string('room');

  /// Account ID of the message author.
  String? get userId => string('uid');

  /// The account's username.
  String? get username => string('username');

  /// The body text as Markdown source.
  MarkdownText? get markdownContent => markdown('content');

  /// Creation time in the API's original format.
  String? get createdAt => string('created_at');

  /// The API's metadata about the message being replied to.
  JsonObject? get reply => object('reply');
}

/// A user's OTTOchat block-list entry.
class ChatBlock extends _ObservedApiObject {
  /// Creates a chat block-list entry from decoded JSON.
  ChatBlock(super.json, {super.parsingMode = JsonParsingMode.lenient})
    : super(strings: const {'username', 'created_at'}, integers: const {'uid'});

  /// Account ID of the blocked user.
  String? get userId => string('uid');

  /// The account's username.
  String? get username => string('username');

  /// When the block was created, in the API's original format.
  String? get createdAt => string('created_at');
}

/// A video record returned in a collection.
class CollectionVideo extends _ObservedApiObject {
  /// Creates a collection video entry from decoded JSON.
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

  /// The collected video's ID (`vid`) as a string.
  String? get id => string('vid');

  /// Account ID of the video uploader.
  String? get userId => string('uid');

  /// The account's username.
  String? get username => string('username');

  /// URL of the user's avatar.
  String? get avatarUrl => string('avatar_url');

  /// Title returned by the API.
  String? get title => string('title');

  /// The title as Markdown source.
  MarkdownText? get markdownTitle => markdown('title');

  /// URL of the cover image.
  String? get coverUrl => string('cover_url');

  /// Video timestamp in the API's original format.
  String? get time => string('time');

  /// The item's ordering value within its collection.
  int? get collectionSortOrder => integer('collection_sort_order');

  /// Number of likes.
  int? get likeCount => integer('like_count');

  /// Number of favorites.
  int? get favoriteCount => integer('favorite_count');

  /// Number of views.
  int? get viewCount => integer('view_count');
}

/// A blog record returned in a collection.
class CollectionBlog extends _ObservedApiObject {
  /// Creates a collection blog entry from decoded JSON.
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

  /// The collected blog's ID (`bid`) as a string.
  String? get id => string('bid');

  /// Account ID of the blog author.
  String? get userId => string('uid');

  /// The account's username.
  String? get username => string('username');

  /// URL of the user's avatar.
  String? get avatarUrl => string('avatar_url');

  /// Title returned by the API.
  String? get title => string('title');

  /// The title as Markdown source.
  MarkdownText? get markdownTitle => markdown('title');

  /// Body text as returned by the API.
  String? get content => string('content');

  /// The body text as Markdown source.
  MarkdownText? get markdownContent => markdown('content');

  /// Blog timestamp in the API's original format.
  String? get time => string('time');

  /// The item's ordering value within its collection.
  int? get collectionSortOrder => integer('collection_sort_order');

  /// ID of the attached video, when present.
  int? get attachedVideoId => integer('attached_vid');

  /// The server's blog type value.
  int? get blogType => integer('blog_type');

  /// ID of the original blog in a forwarded blog.
  int? get forwardedBlogId => integer('forward_bid');

  /// Thumbnail strings in the response. Non-string entries are skipped.
  List<String> get thumbnails =>
      (list('thumbnails') ?? const []).whereType<String>().toList();

  /// Number of likes.
  int? get likeCount => integer('like_count');

  /// Number of favorites.
  int? get favoriteCount => integer('favorite_count');

  /// Number of comments.
  int? get commentCount => integer('comment_count');

  /// Number of views.
  int? get viewCount => integer('view_count');
}

/// The collection assigned to a video or blog and its associated records.
class CollectionDetail extends ApiObject {
  /// Creates a collection detail for the specified [type].
  CollectionDetail(
    super.json, {
    required this.type,
    super.parsingMode = JsonParsingMode.lenient,
  });

  /// Item type used for decoding, either `videos` or `blogs`.
  final String type;

  /// Name of the assigned collection, when present.
  String? get collection => string('collection');

  /// Items decoded according to [type]. Entries that are not objects are skipped.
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

  /// The collection's video records. Empty for blog collections.
  List<CollectionVideo> get videos =>
      type == 'videos' ? items.cast<CollectionVideo>() : const [];

  /// The collection's blog records. Empty for video collections.
  List<CollectionBlog> get blogs =>
      type == 'blogs' ? items.cast<CollectionBlog>() : const [];
}

/// The pinned room notice returned alongside OTTOchat history.
class ChatAnnouncement extends _ObservedApiObject {
  /// Creates a room announcement from decoded JSON.
  ChatAnnouncement(super.json, {super.parsingMode = JsonParsingMode.lenient})
    : super(
        strings: const {'room', 'content', 'updated_at'},
        integers: const {'updated_by'},
        booleans: const {'pinned'},
      );

  /// OTTOchat room identifier.
  String? get room => string('room');

  /// The body text as Markdown source.
  MarkdownText? get markdownContent => markdown('content');

  /// Whether the announcement is pinned.
  bool? get pinned => boolean('pinned');

  /// Last update time in the API's original format.
  String? get updatedAt => string('updated_at');

  /// Account ID of the user who last updated the announcement.
  String? get updatedBy => string('updated_by');
}

/// A chat history response with its room and pinned notice metadata.
class ChatRoomHistory extends ApiObject {
  /// Creates room history from decoded JSON.
  ///
  /// In strict mode, the room name and messages list are required.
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

  /// OTTOchat room identifier.
  String? get room => string('room');

  /// The room's pinned announcement, when one is present.
  ChatAnnouncement? get pinnedAnnouncement {
    final value = object('pinned_announcement');
    return value == null
        ? null
        : ChatAnnouncement(value, parsingMode: parsingMode);
  }

  /// Decoded history messages in the order returned by the API.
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
  /// Creates single-file upload metadata from decoded JSON.
  PresignedUpload(super.json, {super.parsingMode = JsonParsingMode.lenient})
    : super(
        strings: const {'url', 'file_name', 'path'},
        integers: const {'max_file_size', 'video_index', 'media_index'},
      );

  /// Signed URL for transferring the complete file.
  String? get url => string('url');

  /// File name assigned by the upload API.
  String? get fileName => string('file_name');

  /// Storage path returned by the upload API.
  String? get path => string('path');

  /// Maximum accepted file size reported by the server.
  int? get maxFileSize => integer('max_file_size');

  /// Server-assigned video upload index, when present.
  int? get videoIndex => integer('video_index');

  /// Server-assigned media upload index, when present.
  int? get mediaIndex => integer('media_index');
}

/// One signed part in a multipart upload response.
class PresignedUploadPart extends _ObservedApiObject {
  /// Creates signed metadata for one part of an upload.
  PresignedUploadPart(super.json, {super.parsingMode = JsonParsingMode.lenient})
    : super(strings: const {'url'}, integers: const {'part_number'});

  /// Part number to associate with this signed URL.
  int? get partNumber => integer('part_number');

  /// Signed URL for transferring this part.
  String? get url => string('url');
}

/// A multipart signed-upload response.
class MultipartPresignedUpload extends _ObservedApiObject {
  /// Creates multipart upload metadata from decoded JSON.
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

  /// Upload identifier used to complete the multipart upload.
  String? get uploadId => string('upload_id');

  /// File name assigned by the upload API.
  String? get fileName => string('file_name');

  /// Storage path returned by the upload API.
  String? get path => string('path');

  /// Server-assigned video upload index, when present.
  int? get videoIndex => integer('video_index');

  /// Server-assigned media upload index, when present.
  int? get mediaIndex => integer('media_index');

  /// Maximum accepted file size reported by the server.
  int? get maxFileSize => integer('max_file_size');

  /// Number of parts expected by the upload API.
  int? get partCount => integer('part_count');

  /// Minimum part size reported by the server.
  int? get minPartSize => integer('min_part_size');

  /// Signed upload parts in the order returned by the API.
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
  /// Creates a moderation log entry from decoded JSON.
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

  /// Moderation log entry ID.
  int? get id => integer('log_id');

  /// The resource type recorded in the audit log.
  String? get auditType => string('audit_type');

  /// Server-provided code for the moderation action.
  int? get action => integer('action');

  /// The server's integer flag for a decisive action.
  int? get isDecisive => integer('is_decisive');

  /// The server's integer read flag.
  int? get isRead => integer('is_read');

  /// The server's integer unread flag.
  int? get isUnread => integer('is_unread');

  /// Reason supplied for a rejection, when present.
  String? get rejectReason => string('reject_reason');

  /// ID of the record affected by the moderation action.
  String? get targetId => string('target_id');

  /// Additional target metadata from the server.
  JsonObject? get targetDetail => object('target_detail');

  /// Creation time in the API's original format.
  String? get createdAt => string('created_at');
}

/// A moderation queue record with fields shared across supported queue kinds.
class ModerationQueueItem extends _ObservedApiObject {
  /// Creates a moderation queue entry from decoded JSON.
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

  /// The first available content ID for this queue entry.
  String? get id =>
      string('vid') ??
      string('bid') ??
      string('sid') ??
      string('danmaku_id') ??
      string('vcid') ??
      string('bcid') ??
      string('scid');

  /// Account ID associated with the item.
  String? get userId => string('uid');

  /// The account's username.
  String? get username => string('username');

  /// Title returned by the API.
  String? get title => string('title');

  /// The item's content as Markdown, falling back to its introduction.
  MarkdownText? get markdownContent => markdown('content') ?? markdown('intro');

  /// Reason supplied when the item was reported.
  String? get reportReason => string('report_reason');

  /// Whether the current reviewer has already voted on this item.
  bool? get hasVoted => boolean('has_voted');
}

/// Login response containing account identity and token fields.
class LoginResult extends ApiObject {
  /// Creates a login response model.
  LoginResult(super.json, {super.parsingMode = JsonParsingMode.lenient})
    : _fields = _LoginResultFields.fromJson(json, parsingMode: parsingMode);

  final _LoginResultFields _fields;

  /// Account ID of the signed-in user.
  String? get userId => _fields.userId;

  /// Main-site session token returned by a successful sign-in.
  String? get token => _fields.token;

  /// Email address associated with the account.
  String? get email => _fields.email;

  /// URL of the user's avatar.
  String? get avatarUrl => _fields.avatarUrl;

  /// URL of the account's profile cover.
  String? get coverUrl => _fields.coverUrl;

  @override
  JsonObject toJson() => mergeJson(_fields.toJson());
}

/// Login response for the independently operated `otoo.live` platform.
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

  /// Live room ID as a string.
  String? get id => _fields.id;

  /// Title returned by the API.
  String? get title => _fields.title;

  /// The title as Markdown source.
  MarkdownText? get markdownTitle => markdown('title');

  /// URL of the cover image.
  String? get coverUrl => _fields.coverUrl;

  /// The introduction text as returned by the API.
  String? get intro => _fields.intro;

  /// The introduction as Markdown source.
  MarkdownText? get markdownIntro => markdown('intro');

  /// The server's visibility code for the room.
  int? get visibility => _fields.visibility;

  /// Server-provided flag for graphic content.
  int? get isGore => _fields.isGore;

  /// ID of the live room's section, when present.
  String? get sectionId => string('section_id');

  /// ID of the associated post, when present.
  String? get postId => string('bid');

  /// Account ID of the owner.
  String? get ownerId => string('owner_uid');

  /// Name of the room owner.
  String? get ownerName => _fields.ownerName;

  /// The room owner's name as Markdown source.
  MarkdownText? get markdownOwnerName => markdown('owner_name');

  /// URL of the room owner's avatar.
  String? get avatarUrl => _fields.avatarUrl;

  /// Creation time in the API's original format.
  String? get createdAt => string('created_at');

  /// Start time for the stream, in the API's original format.
  String? get startedAt => string('started_at');

  /// Most recent start time recorded for the room.
  String? get lastStartedAt => string('last_started_at');

  /// Whether the server reports the room as live.
  bool? get online => _fields.online;

  /// The viewer count reported for the room.
  int? get viewers => _fields.viewers;

  /// Server-provided code identifying the stream source.
  int? get liveSource => _fields.liveSource;

  /// Associated Bilibili live room ID, when present.
  String? get biliRoomId => string('bili_room_id');

  /// Bilibili playback URL, when present.
  String? get biliPlayUrl => string('bili_play_url');

  /// Stream URL supplied by the live site.
  String? get streamUrl => _fields.streamUrl;

  /// HLS playback URL supplied by the live site.
  String? get hlsUrl => _fields.hlsUrl;

  /// The raw list of tags supplied for the live room.
  List<Object?>? get tags => _fields.tags;

  /// Whether the current account follows the room, when reported.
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

  /// Display name of the playback line.
  String? get name => _fields.name;

  /// Base URL advertised for this playback line.
  String? get baseUrl => _fields.baseUrl;

  @override
  JsonObject toJson() => mergeJson(_fields.toJson());
}

/// Authenticated account, room, and live-state response from `/api/auth/me`.
class LiveAccountState extends ApiObject {
  /// Creates a live account-state model.
  LiveAccountState(super.json, {super.parsingMode = JsonParsingMode.lenient});

  /// Account details returned by the live site.
  ApiObject? get user => _nestedObject('user');

  /// Room details associated with the account, when present.
  ApiObject? get room => _nestedObject('room');

  /// The account's current live state, when present.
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

  /// Nested settings object, including fields without dedicated accessors.
  ApiObject? get settings {
    final value = json['settings'];
    return value is Map
        ? ApiObject(asJsonObject(value), parsingMode: parsingMode)
        : null;
  }

  /// The site announcement body as Markdown source.
  MarkdownText? get announcement => settings?.markdown('announcement');

  /// The site announcement title as Markdown source.
  MarkdownText? get announcementTitle =>
      settings?.markdown('announcement_title');
}

/// Current-account profile response.
class Profile extends ApiObject {
  /// Creates a profile model.
  Profile(super.json, {super.parsingMode = JsonParsingMode.lenient})
    : _fields = _ProfileFields.fromJson(json, parsingMode: parsingMode);

  final _ProfileFields _fields;

  /// Account ID for this profile.
  String? get userId => _fields.userId;

  /// The account's username.
  String? get username => _fields.username;

  /// Email address associated with the account.
  String? get email => _fields.email;

  /// The introduction text as returned by the API.
  String? get intro => _fields.intro;

  /// The introduction as Markdown source.
  MarkdownText? get markdownIntro => markdown('intro');

  /// Phone number associated with the account.
  String? get phone => _fields.phone;

  /// QQ account identifier.
  String? get qq => _fields.qq;

  /// Profile gender value as represented by the API.
  String? get sex => _fields.sex;

  /// Creation time in the API's original format.
  String? get createdAt => _fields.createdAt;

  /// The account's honour title, when present.
  String? get honour => _fields.honour;

  /// The account's experience points.
  int? get experience => _fields.experience;

  /// Whether the account is an administrator.
  bool? get isAdmin => _fields.isAdmin;

  /// Numeric moderation status returned as `is_audit`.
  int? get auditStatus => _fields.auditStatus;

  /// Whether [auditStatus] is nonzero. Returns null when it is absent.
  bool? get isAuditor {
    final status = _fields.auditStatus;
    return status == null ? null : status != 0;
  }

  /// Whether the profile allows display of graphic static-image content.
  bool? get showSeigaGore => _fields.showSeigaGore;

  /// Whether password-based login is enabled for the account.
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

  /// Numeric static-image record ID (`sid`).
  int? get id => _fields.id;

  /// Title returned by the API.
  String? get title => _fields.title;

  /// The title as Markdown source.
  MarkdownText? get markdownTitle => markdown('title');

  /// URL of the cover image.
  String? get coverUrl => _fields.coverUrl;

  /// Number of image pages in this record.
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

  /// Media-library record ID (`media_id`) as a string.
  String? get id => _fields.id;

  /// Title returned by the API.
  String? get title => _fields.title;

  /// The title as Markdown source.
  MarkdownText? get markdownTitle => markdown('title');

  /// File extension reported by the media API.
  String? get extension => _fields.extension;

  /// URL of the cover image.
  String? get coverUrl => _fields.coverUrl;

  /// Account ID of the uploader.
  String? get userId => _fields.userId;

  /// Tag text as represented by the media API.
  String? get tag => _fields.tag;

  /// Original source of the media, as supplied by the API.
  String? get originalSource => _fields.originalSource;

  /// Server-provided media category.
  String? get mediaType => _fields.mediaType;

  /// Copyright classification as represented by the media API.
  String? get copyrightType => _fields.copyrightType;

  /// File size in bytes.
  int? get fileSize => _fields.fileSize;

  /// Creation time in the API's original format.
  String? get createdAt => _fields.createdAt;

  /// The account's username.
  String? get username => _fields.username;

  /// URL of the user's avatar.
  String? get avatarUrl => _fields.avatarUrl;

  /// The introduction text as returned by the API.
  String? get intro => _fields.intro;

  /// The introduction as Markdown source.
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

  /// Storage key for the directory being listed.
  String? get objectKey => _fields.objectKey;

  /// Raw child directory entries returned by the media API.
  List<Object?>? get directories => _fields.directories;

  /// Media files in this directory, or null when the file list is absent.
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

  /// ID of the associated media record.
  String? get mediaId => _fields.mediaId;

  /// Display name of the file in the listing.
  String? get name => _fields.name;

  /// File extension reported by the media API.
  String? get extension => _fields.extension;

  /// File size in bytes.
  int? get fileSize => _fields.fileSize;

  /// Creation time in the API's original format.
  String? get createdAt => _fields.createdAt;

  /// The server's moderation status for this record.
  String? get auditStatus => _fields.auditStatus;

  @override
  JsonObject toJson() => mergeJson(_fields.toJson());
}

/// Download or platform-release metadata returned by the download center.
class DownloadMetadata extends ApiObject {
  /// Creates the download metadata model.
  DownloadMetadata(super.json, {super.parsingMode = JsonParsingMode.lenient});

  /// Android release metadata, when available.
  DownloadRelease? get android => _release('android');

  /// iOS release metadata, when available.
  DownloadRelease? get ios => _release('ios');

  /// OTTOmedia release metadata, when available.
  DownloadRelease? get ottoMedia => _release('ottomedia');

  /// Static-image app release metadata, when available.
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

  /// Version string reported by the download center.
  String? get version => _fields.version;

  /// Download URL for this release.
  String? get url => _fields.url;

  /// Download size reported by the release metadata.
  int? get size => _fields.size;

  /// Minimum version enforced by the release metadata, when supplied.
  String? get forceMinVersion => _fields.forceMinVersion;

  /// Release notes as returned by the download center.
  String? get changelog => _fields.changelog;

  /// The release notes as Markdown source.
  MarkdownText? get markdownChangelog => markdown('changelog');

  @override
  JsonObject toJson() => mergeJson(_fields.toJson());
}

/// Launch-screen artwork URLs returned by the site API.
class LaunchScreen extends ApiObject {
  /// Creates a launch-screen model.
  LaunchScreen(super.json, {super.parsingMode = JsonParsingMode.lenient});

  /// URL of the default launch artwork.
  String? get url => string('launch_screen_url');

  /// URL of the dark-theme launch artwork.
  String? get darkUrl => string('dark_launch_screen_url');
}

/// Generic model for a channel.
class Channel extends ApiObject {
  /// Creates a channel model.
  Channel(super.json, {super.parsingMode = JsonParsingMode.lenient})
    : _fields = _ChannelFields.fromJson(json, parsingMode: parsingMode);

  final _ChannelFields _fields;

  /// Channel ID as a string.
  String? get id => _fields.id;

  /// Display name of the channel.
  String? get name => _fields.name;

  /// The channel name as Markdown source.
  MarkdownText? get markdownName => markdown('channel_name');

  /// Account ID of the owner.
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

  /// Channel section ID as a string.
  String? get id => _fields.id;

  /// Display name of the section.
  String? get name => _fields.name;

  /// The section description as returned by the API.
  String? get description => _fields.description;

  /// The description as Markdown source.
  MarkdownText? get markdownDescription => markdown('description');

  /// URL of the section icon.
  String? get iconUrl => _fields.iconUrl;

  /// Ordering value within the channel.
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

  /// Account ID of the channel member.
  String? get userId => _fields.userId;

  /// The account's username.
  String? get username => _fields.username;

  /// URL of the user's avatar.
  String? get avatarUrl => _fields.avatarUrl;

  /// The member's role within the channel.
  String? get role => _fields.role;

  /// The membership status code supplied by the channel API.
  String? get status => _fields.status;

  /// Time the membership began, in the API's original format.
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

  /// Channel announcement ID as a string.
  String? get id => _fields.id;

  /// Title returned by the API.
  String? get title => _fields.title;

  /// Body text as returned by the API.
  String? get content => _fields.content;

  /// The body text as Markdown source.
  MarkdownText? get markdownContent => markdown('content');

  /// Ordering value within the channel.
  int? get sortOrder => _fields.sortOrder;

  /// Creation time in the API's original format.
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

  /// Resource type of the referenced content.
  String? get type => _fields.type;

  /// ID of the referenced content.
  String? get contentId => _fields.contentId;

  /// ID of the associated section, when present.
  String? get sectionId => _fields.sectionId;

  /// Ordering value for the content reference.
  int? get sortOrder => _fields.sortOrder;

  /// Title returned by the API.
  String? get title => _fields.title;

  /// URL of the cover image.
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

  /// Resource type of the pinned content.
  String? get type => _fields.type;

  /// ID of the referenced content.
  String? get contentId => _fields.contentId;

  /// Ordering value for the pin.
  int? get sortOrder => _fields.sortOrder;

  /// Title returned by the API.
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

  /// Account ID of the blocked channel user.
  String? get userId => _fields.userId;

  /// The account's username.
  String? get username => _fields.username;

  /// Reason provided for adding this user to the channel blacklist.
  String? get reason => _fields.reason;

  /// The blacklist reason as Markdown source.
  MarkdownText? get markdownReason => markdown('reason');

  /// Whether the server marks the blacklist reason as visible.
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

  /// Body text as returned by the API.
  String? get content => _fields.content;

  /// The body text as Markdown source.
  MarkdownText? get markdownContent => markdown('content');

  /// Account ID of the comment author.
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

  /// Danmaku ID as a string.
  String? get id => _fields.id;

  /// Text displayed in the danmaku.
  String? get text => _fields.text;

  /// Playback position at which the danmaku appears.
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
      json['danmaku_id'] is int
          ? {...json, 'danmaku_id': json['danmaku_id'].toString()}
          : json,
      parsingMode: parsingMode,
      stringFields: {'danmaku_id', 'text'},
      numberFields: {'time'},
    ),
  );

  JsonObject toJson() => _$DanmakuFieldsToJson(this);
}

/// A typed API response with its original decoded envelope.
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

  /// Original decoded response object, before model parsing or field filtering.
  ///
  /// A non-object JSON payload is stored under the `value` key.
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
///
/// Fields with null values are omitted from the request body.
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

  /// New username.
  final String? username;

  /// New email address.
  final String? email;

  /// New phone number.
  final String? phone;

  /// New QQ account identifier.
  final String? qq;

  /// New profile introduction as Markdown source.
  @JsonKey(toJson: _markdownSource)
  final MarkdownText? intro;

  /// New profile gender value in the API's format.
  final String? sex;

  /// New honour title.
  final String? honour;

  /// Whether to show graphic static-image content.
  @JsonKey(name: 'show_seiga_gore')
  final bool? showSeigaGore;

  /// Whether to enable password-based login.
  @JsonKey(name: 'allow_password_login')
  final bool? allowPasswordLogin;

  /// Encodes known profile fields using the API's JSON key names.
  JsonObject toJson() => _$ProfileUpdateRequestToJson(this);
}

/// Known fields used to create or update a channel section.
///
/// Fields with null values are omitted from the request body.
@JsonSerializable(includeIfNull: false, createFactory: false)
class ChannelSectionRequest {
  /// Creates a channel-section request.
  const ChannelSectionRequest({
    this.name,
    this.description,
    this.iconUrl,
    this.sortOrder,
  });

  /// Display name to assign to the section.
  @JsonKey(name: 'section_name')
  final String? name;

  /// Section description as Markdown source.
  @JsonKey(toJson: _markdownSource)
  final MarkdownText? description;

  /// URL to use for the section icon.
  @JsonKey(name: 'icon_url')
  final String? iconUrl;

  /// Ordering value to assign to the section.
  @JsonKey(name: 'sort_order')
  final int? sortOrder;

  /// Encodes section fields using the API's JSON key names.
  JsonObject toJson() => _$ChannelSectionRequestToJson(this);
}

/// Known fields that can be edited on a media-library record.
///
/// Fields with null values are omitted from the request body.
@JsonSerializable(includeIfNull: false, createFactory: false)
class MediaUpdateRequest {
  /// Creates a media update request.
  const MediaUpdateRequest({this.title, this.intro, this.tag, this.coverUrl});

  /// New title for the media record.
  final String? title;

  /// New introduction as Markdown source.
  @JsonKey(toJson: _markdownSource)
  final MarkdownText? intro;

  /// New tag text.
  final String? tag;

  /// URL to use for the media cover.
  @JsonKey(name: 'cover_url')
  final String? coverUrl;

  /// Encodes media fields using the API's JSON key names.
  JsonObject toJson() => _$MediaUpdateRequestToJson(this);
}

String? _markdownSource(MarkdownText? value) => value?.source;
