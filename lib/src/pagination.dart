import 'dart:async';

import 'models.dart';

/// Loads one page using the service's offset and limit convention.
typedef ApiPageLoader<T> = Future<ApiPage<T>> Function({
  required int offset,
  required int limit,
});

/// Accumulates offset-based API pages for paged and infinite-scroll views.
class ApiPager<T> {
  /// Creates a pager. [loader] adapts the target endpoint to offset and limit.
  ApiPager({
    required this.loader,
    this.pageSize = 20,
    this.initialOffset = 0,
    this.onChanged,
  }) : assert(pageSize > 0),
       assert(initialOffset >= 0),
       _nextOffset = initialOffset {
    if (pageSize <= 0) {
      throw ArgumentError.value(pageSize, 'pageSize', 'Must be positive.');
    }
    if (initialOffset < 0) {
      throw ArgumentError.value(
        initialOffset,
        'initialOffset',
        'Must not be negative.',
      );
    }
  }

  /// Fetches a page. Adapt page-based or cursor-based APIs in this callback.
  final ApiPageLoader<T> loader;

  /// Requested number of items per page.
  final int pageSize;

  /// Initial offset used by the first load.
  final int initialOffset;

  /// Called when loading state or results change.
  final void Function()? onChanged;

  final List<T> _items = [];
  int _nextOffset;
  int? _totalCount;
  bool _hasMore = true;
  bool _isLoading = false;
  Object? _error;
  Future<void>? _inFlight;
  int _generation = 0;

  /// Accumulated results, exposed as an immutable snapshot.
  List<T> get items => List<T>.unmodifiable(_items);

  /// The next offset that will be passed to [loader].
  int get nextOffset => _nextOffset;

  /// Total item count when the server returned it.
  int? get totalCount => _totalCount;

  /// Whether another page can be requested.
  bool get hasMore => _hasMore;

  /// Whether a page request is in progress.
  bool get isLoading => _isLoading;

  /// Most recent loading error, cleared when a request is retried.
  Object? get error => _error;

  /// Requests the next page. Concurrent calls share the same request.
  Future<void> loadNextPage() {
    final currentRequest = _inFlight;
    if (currentRequest != null) return currentRequest;
    if (!_hasMore) return Future<void>.value();

    final generation = _generation;
    final offset = _nextOffset;
    _isLoading = true;
    _error = null;
    onChanged?.call();

    final request = Future<void>.microtask(() => _loadPage(generation, offset));
    _inFlight = request;
    return request;
  }

  /// Clears accumulated state and loads the first page again.
  Future<void> refresh() {
    _generation++;
    _inFlight = null;
    _items.clear();
    _nextOffset = initialOffset;
    _totalCount = null;
    _hasMore = true;
    _isLoading = false;
    _error = null;
    onChanged?.call();
    return loadNextPage();
  }

  Future<void> _loadPage(int generation, int offset) async {
    try {
      final page = await loader(offset: offset, limit: pageSize);
      if (generation != _generation) return;

      _items.addAll(page.items);
      _nextOffset = offset + pageSize;
      _totalCount = page.totalCount ?? _totalCount;
      _hasMore = _totalCount == null
          ? page.items.length == pageSize
          : _nextOffset < _totalCount!;
    } catch (error) {
      if (generation == _generation) _error = error;
    } finally {
      if (generation == _generation) {
        _isLoading = false;
        _inFlight = null;
        onChanged?.call();
      }
    }
  }
}
