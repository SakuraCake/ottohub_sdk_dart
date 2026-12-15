import 'dart:collection';

import 'config.dart';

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

/// Validates declared model fields or normalizes their common API encodings.
Map<String, dynamic> _prepareApiModelJson(
  JsonObject json, {
  required JsonParsingMode parsingMode,
  Set<String> stringFields = const {},
  Set<String> integerFields = const {},
  Set<String> numberFields = const {},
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

/// Preserves response fields while offering typed accessors for known fields.
class ApiObject {
  /// Creates a model from a JSON object.
  ApiObject(JsonObject json, {this.parsingMode = JsonParsingMode.lenient})
    : json = UnmodifiableMapView(json);

  /// Original response fields, including fields unknown to this SDK version.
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

  /// Converts this model back to JSON.
  JsonObject toJson() => Map<String, Object?>.from(json);

  /// Merges generated known fields into the preserved response object.
  JsonObject mergeJson(JsonObject generatedFields) => {
    ...json,
    ...generatedFields,
  };
}

/// Generic model for video records.
class Video extends ApiObject {
  /// Creates a video model.
  Video(super.json, {super.parsingMode = JsonParsingMode.lenient})
    : _fields = _VideoFields.fromJson(json, parsingMode: parsingMode);

  final _VideoFields _fields;

  String? get id => _fields.id;
  String? get title => _fields.title;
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
  String? get content => _fields.content;
  String? get userId => _fields.userId;

  @override
  JsonObject toJson() => mergeJson(_fields.toJson());
}

/// Generic model for a user profile or user-list entry.
class User extends ApiObject {
  /// Creates a user model.
  User(super.json, {super.parsingMode = JsonParsingMode.lenient})
    : _fields = _UserFields.fromJson(json, parsingMode: parsingMode);

  final _UserFields _fields;

  String? get id => _fields.id;
  String? get username => _fields.username;
  String? get avatarUrl => _fields.avatarUrl;

  @override
  JsonObject toJson() => mergeJson(_fields.toJson());
}

/// Login response containing account identity and token fields.
class LoginResult extends ApiObject {
  /// Creates a login response model.
  LoginResult(super.json, {super.parsingMode = JsonParsingMode.lenient})
    : _fields = _LoginResultFields.fromJson(json, parsingMode: parsingMode);

  final _LoginResultFields _fields;

  String? get userId => _fields.userId;
  String? get token => _fields.token;

  @override
  JsonObject toJson() => mergeJson(_fields.toJson());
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
  String? get extension => _fields.extension;
  String? get coverUrl => _fields.coverUrl;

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
  List<Object?>? get files => _fields.files;

  @override
  JsonObject toJson() => mergeJson(_fields.toJson());
}

/// Generic model for a channel.
class Channel extends ApiObject {
  /// Creates a channel model.
  Channel(super.json, {super.parsingMode = JsonParsingMode.lenient})
    : _fields = _ChannelFields.fromJson(json, parsingMode: parsingMode);

  final _ChannelFields _fields;

  String? get id => _fields.id;
  String? get name => _fields.name;
  String? get ownerId => _fields.ownerId;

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
      json,
      parsingMode: parsingMode,
      stringFields: {'uid', 'username', 'avatar_url'},
    ),
  );

  JsonObject toJson() => _$UserFieldsToJson(this);
}

@JsonSerializable(includeIfNull: false)
class _LoginResultFields {
  const _LoginResultFields({this.userId, this.token});

  @JsonKey(name: 'uid', fromJson: readApiString)
  final String? userId;
  final String? token;

  factory _LoginResultFields.fromJson(
    JsonObject json, {
    required JsonParsingMode parsingMode,
  }) => _$LoginResultFieldsFromJson(
    _prepareApiModelJson(
      json,
      parsingMode: parsingMode,
      stringFields: {'uid', 'token'},
    ),
  );

  JsonObject toJson() => _$LoginResultFieldsToJson(this);
}

@JsonSerializable(includeIfNull: false)
class _ProfileFields {
  const _ProfileFields({this.userId, this.username, this.email, this.intro});

  @JsonKey(name: 'uid', fromJson: readApiString)
  final String? userId;
  final String? username;
  final String? email;
  final String? intro;

  factory _ProfileFields.fromJson(
    JsonObject json, {
    required JsonParsingMode parsingMode,
  }) => _$ProfileFieldsFromJson(
    _prepareApiModelJson(
      json,
      parsingMode: parsingMode,
      stringFields: {'uid', 'username', 'email', 'intro'},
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
  const _MediaFields({this.id, this.title, this.extension, this.coverUrl});

  @JsonKey(name: 'media_id', fromJson: readApiString)
  final String? id;
  final String? title;
  final String? extension;
  @JsonKey(name: 'cover_url')
  final String? coverUrl;

  factory _MediaFields.fromJson(
    JsonObject json, {
    required JsonParsingMode parsingMode,
  }) => _$MediaFieldsFromJson(
    _prepareApiModelJson(
      json,
      parsingMode: parsingMode,
      stringFields: {'media_id', 'title', 'extension', 'cover_url'},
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
