part of '../client.dart';

typedef _ModelDecoder<T extends ApiObject> = T Function(
  JsonObject json, {
  required JsonParsingMode parsingMode,
});

class _ApiService {
  _ApiService(this.client);

  /// The client that owns this service's configuration and session state.
  final OttohubClient client;

  /// Sends a request and decodes its payload with [decode].
  Future<ApiResponse<T>> call<T>({
    required String method,
    required String path,
    required JsonDecoder<T> decode,
    ApiHost host = ApiHost.main,
    Map<String, Object?>? query,
    Map<String, String> headers = const {},
    Object? body,
    bool formEncoded = false,
    OttohubCancellationToken? cancellationToken,
  }) => client._request<T>(
    method: method,
    path: path,
    decode: decode,
    host: host,
    query: query,
    headers: headers,
    body: body,
    formEncoded: formEncoded,
    cancellationToken: cancellationToken,
  );

  /// Decodes records from [listKey] and reads optional pagination metadata.
  ///
  /// [alternateListKey] is used when [listKey] is absent. If the selected list
  /// key is absent, [singletonKeys] can identify a single-record payload.
  Future<ApiResponse<ApiPage<T>>> page<T extends ApiObject>({
    required String method,
    required String path,
    required String listKey,
    required _ModelDecoder<T> model,
    String? alternateListKey,
    bool allowBareList = false,
    List<String> singletonKeys = const [],
    String? totalKey,
    ApiHost host = ApiHost.main,
    Map<String, Object?>? query,
    Map<String, String> headers = const {},
    Object? body,
    OttohubCancellationToken? cancellationToken,
  }) => call<ApiPage<T>>(
    method: method,
    path: path,
    host: host,
    query: query,
    headers: headers,
    body: body,
    cancellationToken: cancellationToken,
    decode: (value) {
      final parsingMode = client.options.jsonParsingMode;
      if (allowBareList && value is List) {
        value = <String, Object?>{listKey: value};
      }
      if (value is! Map && parsingMode == JsonParsingMode.strict) {
        throw FormatException('Expected an object for $path response data.');
      }
      final data = value is Map ? asJsonObject(value) : <String, Object?>{};
      final key = alternateListKey != null && !data.containsKey(listKey)
          ? alternateListKey
          : listKey;
      final single =
          !data.containsKey(key) && singletonKeys.any(data.containsKey);
      final rawList = single ? [data] : data[key];
      if (parsingMode == JsonParsingMode.strict &&
          !single &&
          !data.containsKey(key)) {
        throw FormatException('Missing "$listKey" in $path response.');
      }
      if (parsingMode == JsonParsingMode.strict && rawList is! List) {
        throw FormatException('Expected "$listKey" to be a list in $path.');
      }
      if (parsingMode == JsonParsingMode.strict &&
          (rawList as List).any((entry) => entry is! Map)) {
        throw FormatException(
          'Expected every "$listKey" item to be an object.',
        );
      }
      final items = rawList is List
          ? rawList
                .whereType<Map>()
                .map(
                  (entry) =>
                      model(asJsonObject(entry), parsingMode: parsingMode),
                )
                .toList(growable: false)
          : <T>[];
      final pagination = data['pagination'];
      if (parsingMode == JsonParsingMode.strict &&
          pagination != null &&
          pagination is! Map) {
        throw FormatException(
          'Expected "pagination" to be an object in $path.',
        );
      }
      final paginationTotal = pagination is Map
          ? asJsonObject(pagination)['total']
          : null;
      final totalCount =
          readApiInt(data[totalKey ?? 'total_count']) ??
          readApiInt(paginationTotal);
      final hasMoreValue =
          data['has_more'] ??
          (pagination is Map ? asJsonObject(pagination)['has_more'] : null);
      final nextCursor =
          data['next_cursor'] ??
          (pagination is Map ? asJsonObject(pagination)['next_cursor'] : null);
      final nextPage = readApiInt(
        data['next_page'] ??
            (pagination is Map ? asJsonObject(pagination)['next_page'] : null),
      );
      if (parsingMode == JsonParsingMode.strict &&
          hasMoreValue != null &&
          hasMoreValue is! bool) {
        throw FormatException('Expected a boolean has_more value in $path.');
      }
      if (parsingMode == JsonParsingMode.strict &&
          ((data.containsKey(totalKey ?? 'total_count') &&
                  data[totalKey ?? 'total_count'] != null &&
                  readApiInt(data[totalKey ?? 'total_count']) == null) ||
              (pagination is Map &&
                  asJsonObject(pagination).containsKey('total') &&
                  paginationTotal != null &&
                  readApiInt(paginationTotal) == null))) {
        throw FormatException('Expected an integer total count in $path.');
      }
      return ApiPage<T>(
        items: items,
        totalCount: totalCount,
        pagination: pagination is Map ? asJsonObject(pagination) : null,
        hasMore: hasMoreValue is bool ? hasMoreValue : null,
        nextCursor: nextCursor,
        nextPage: nextPage,
      );
    },
  );

  /// Decodes an object with [model] using the client's JSON parsing mode.
  Future<ApiResponse<T>> object<T extends ApiObject>({
    required String method,
    required String path,
    required _ModelDecoder<T> model,
    ApiHost host = ApiHost.main,
    Map<String, Object?>? query,
    Map<String, String> headers = const {},
    Object? body,
    bool formEncoded = false,
    OttohubCancellationToken? cancellationToken,
  }) => call<T>(
    method: method,
    path: path,
    host: host,
    query: query,
    headers: headers,
    body: body,
    formEncoded: formEncoded,
    cancellationToken: cancellationToken,
    decode: (value) =>
        model(asJsonObject(value), parsingMode: client.options.jsonParsingMode),
  );

  /// Adds the current main-site token to the supplied query parameters.
  JsonObject tokenQuery(Map<String, Object?>? values) => {
    ...?values,
    if (client.token != null) 'token': client.token,
  };

  /// Adds the current main-site token to the supplied JSON body fields.
  JsonObject tokenBody([JsonObject? values]) => {
    ...?values,
    if (client.token != null) 'token': client.token,
  };
}
