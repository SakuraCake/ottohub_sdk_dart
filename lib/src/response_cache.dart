import 'dart:collection';

import 'package:http/http.dart' as http;

/// Cache contract configured through `OttohubOptions.responseCache`.
abstract interface class OttohubResponseCache {
  /// Returns a cached response, or null when no fresh entry exists.
  http.Response? read(String key);

  /// Stores a successful response for the configured cache lifetime.
  void write(String key, http.Response response);

  /// Removes all cached responses.
  void clear();
}

/// In-memory least-recently-used cache for successful GET responses.
///
/// Caching is opt-in. Responses with `Cache-Control: no-store` or `no-cache`
/// are excluded by the SDK before this cache is called.
class MemoryOttohubResponseCache implements OttohubResponseCache {
  /// Creates a bounded cache with a fixed lifetime for each response.
  MemoryOttohubResponseCache({
    this.maxAge = const Duration(minutes: 1),
    this.maxEntries = 100,
  }) {
    if (maxAge <= Duration.zero) {
      throw ArgumentError.value(maxAge, 'maxAge', 'Must be positive.');
    }
    if (maxEntries <= 0) {
      throw ArgumentError.value(maxEntries, 'maxEntries', 'Must be positive.');
    }
  }

  /// Maximum age of a cached response.
  final Duration maxAge;

  /// Maximum number of responses retained in memory.
  final int maxEntries;

  final LinkedHashMap<String, _CachedResponse> _entries = LinkedHashMap();

  @override
  http.Response? read(String key) {
    final entry = _entries.remove(key);
    if (entry == null) return null;
    if (DateTime.now().difference(entry.createdAt) >= maxAge) return null;
    _entries[key] = entry;
    return entry.response;
  }

  @override
  void write(String key, http.Response response) {
    _entries.remove(key);
    _entries[key] = _CachedResponse(_copyResponse(response), DateTime.now());
    while (_entries.length > maxEntries) {
      _entries.remove(_entries.keys.first);
    }
  }

  @override
  void clear() => _entries.clear();

  static http.Response _copyResponse(http.Response response) =>
      http.Response.bytes(
        response.bodyBytes,
        response.statusCode,
        headers: response.headers,
        reasonPhrase: response.reasonPhrase,
      );
}

class _CachedResponse {
  const _CachedResponse(this.response, this.createdAt);

  final http.Response response;
  final DateTime createdAt;
}
