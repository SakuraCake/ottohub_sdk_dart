import 'dart:collection';
import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

/// Cache contract configured through `OttohubOptions.responseCache`.
abstract interface class OttohubResponseCache {
  /// Returns a cached response for an opaque key, or null on a cache miss.
  http.Response? read(String key);

  /// Stores a successful response for the configured cache lifetime.
  void write(String key, http.Response response);

  /// Removes all cached responses.
  void clear();
}

/// Optional cache capability for retaining stale entries for HTTP validation.
abstract interface class OttohubValidatingResponseCache
    implements OttohubResponseCache {
  /// Returns a retained response even when its freshness lifetime has elapsed.
  http.Response? readStale(String key);
}

/// In-memory least-recently-used cache for successful GET responses.
///
/// Assign it to `OttohubOptions.responseCache` to enable caching. The SDK
/// excludes responses marked `Cache-Control: no-store`. Responses marked
/// `no-cache` can be retained for revalidation when they carry a validator.
/// Expired entries stay available for revalidation until eviction or [clear].
class MemoryOttohubResponseCache implements OttohubValidatingResponseCache {
  /// Creates a cache with positive limits for freshness, entries, and bytes.
  MemoryOttohubResponseCache({
    required this.maxAge,
    required this.maxEntries,
    required this.maxBytes,
  }) {
    if (maxAge <= Duration.zero) {
      throw ArgumentError.value(maxAge, 'maxAge', 'Must be positive.');
    }
    if (maxEntries <= 0) {
      throw ArgumentError.value(maxEntries, 'maxEntries', 'Must be positive.');
    }
    if (maxBytes <= 0) {
      throw ArgumentError.value(maxBytes, 'maxBytes', 'Must be positive.');
    }
  }

  /// Maximum freshness lifetime. Server cache headers can shorten it.
  final Duration maxAge;

  /// Maximum number of responses retained in memory.
  final int maxEntries;

  /// Budget for body bytes and UTF-8 bytes of keys, headers and reason phrases.
  final int maxBytes;

  final LinkedHashMap<String, _CachedResponse> _entries = LinkedHashMap();
  final Stopwatch _clock = Stopwatch()..start();
  int _totalBytes = 0;

  @override
  http.Response? read(String key) {
    final entry = _entries[key];
    if (entry == null) return null;
    if (_clock.elapsed >= entry.expiresAt) {
      return null;
    }
    _touch(key, entry);
    return entry.response;
  }

  @override
  http.Response? readStale(String key) {
    final entry = _entries[key];
    if (entry == null) return null;
    _touch(key, entry);
    return entry.response;
  }

  @override
  void write(String key, http.Response response) {
    _remove(key);
    if (response.bodyBytes.length > maxBytes) return;
    final size = _sizeOf(key, response);
    if (size > maxBytes) return;
    final freshness = _freshnessLifetime(response, maxAge);
    final requiresValidation =
        response.headers.containsKey('etag') ||
        response.headers.containsKey('last-modified');
    if (freshness <= Duration.zero && !requiresValidation) {
      return;
    }
    while (_entries.length >= maxEntries || _totalBytes + size > maxBytes) {
      _remove(_entries.keys.first);
    }
    _entries[key] = _CachedResponse(
      _copyResponse(response),
      _clock.elapsed + freshness,
      size,
    );
    _totalBytes += size;
  }

  @override
  void clear() {
    _entries.clear();
    _totalBytes = 0;
  }

  void _remove(String key) {
    final entry = _entries.remove(key);
    if (entry != null) _totalBytes -= entry.size;
  }

  void _touch(String key, _CachedResponse entry) {
    _entries.remove(key);
    _entries[key] = entry;
  }

  static Duration _freshnessLifetime(
    http.Response response,
    Duration configuredMaxAge,
  ) {
    final directives = _cacheControlDirectives(
      response.headers['cache-control'],
    );
    if (directives.containsKey('no-cache')) return Duration.zero;
    final maxAge = int.tryParse(directives['max-age'] ?? '');
    var freshness = configuredMaxAge;
    final age = int.tryParse(response.headers['age'] ?? '') ?? 0;
    final responseDate = _parseHttpDate(response.headers['date'] ?? '');
    final apparentAge = responseDate == null
        ? Duration.zero
        : DateTime.now().toUtc().difference(responseDate);
    final nonNegativeApparentAge = apparentAge.isNegative
        ? Duration.zero
        : apparentAge;
    final currentAge = nonNegativeApparentAge > Duration(seconds: age)
        ? nonNegativeApparentAge
        : Duration(seconds: age);
    if (maxAge != null) {
      final serverFreshness = Duration(seconds: maxAge) - currentAge;
      if (serverFreshness < freshness) freshness = serverFreshness;
    } else if (response.headers['expires'] case final expires?) {
      final expiration = _parseHttpDate(expires);
      if (expiration != null) {
        final date = responseDate ?? DateTime.now().toUtc();
        final lifetime = expiration.difference(date) - currentAge;
        if (lifetime < freshness) freshness = lifetime;
      }
    }
    return freshness;
  }

  static Map<String, String> _cacheControlDirectives(String? value) {
    if (value == null) return const {};
    final directives = <String, String>{};
    for (final directive in value.split(',')) {
      final parts = directive.trim().split('=');
      if (parts.first.isNotEmpty) {
        directives[parts.first.toLowerCase()] = parts.length == 2
            ? parts.last.replaceAll('"', '')
            : '';
      }
    }
    return directives;
  }

  static DateTime? _parseHttpDate(String value) {
    final match = RegExp(
      r'^[A-Za-z]{3}, (\d{2}) ([A-Za-z]{3}) (\d{4}) (\d{2}):(\d{2}):(\d{2}) GMT$',
    ).firstMatch(value.trim());
    if (match == null) return DateTime.tryParse(value);
    const months = {
      'jan': 1,
      'feb': 2,
      'mar': 3,
      'apr': 4,
      'may': 5,
      'jun': 6,
      'jul': 7,
      'aug': 8,
      'sep': 9,
      'oct': 10,
      'nov': 11,
      'dec': 12,
    };
    final month = months[match[2]!.toLowerCase()];
    if (month == null) return null;
    final date = DateTime.utc(
      int.parse(match[3]!),
      month,
      int.parse(match[1]!),
      int.parse(match[4]!),
      int.parse(match[5]!),
      int.parse(match[6]!),
    );
    return date;
  }

  static int _sizeOf(String key, http.Response response) {
    var size = response.bodyBytes.length + utf8.encode(key).length;
    for (final entry in response.headers.entries) {
      size += utf8.encode(entry.key).length + utf8.encode(entry.value).length;
    }
    if (response.reasonPhrase case final reason?) {
      size += utf8.encode(reason).length;
    }
    return size;
  }

  static http.Response _copyResponse(http.Response response) =>
      http.Response.bytes(
        Uint8List.fromList(response.bodyBytes).asUnmodifiableView(),
        response.statusCode,
        headers: Map.unmodifiable(response.headers),
        reasonPhrase: response.reasonPhrase,
      );
}

class _CachedResponse {
  const _CachedResponse(this.response, this.expiresAt, this.size);

  final http.Response response;
  final Duration expiresAt;
  final int size;
}
