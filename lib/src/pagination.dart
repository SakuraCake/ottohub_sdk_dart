import 'dart:async';

import 'models.dart';

/// Loads one page using the service's offset and limit convention.
typedef ApiPageLoader<T> = Future<ApiPage<T>> Function({
  required int offset,
  required int limit,
});

/// Decides whether an offset-based pager has another page.
typedef ApiHasMore<T> = bool Function(ApiPage<T> page, int nextOffset);

/// Extracts a stable key for optional duplicate removal.
typedef ApiItemKey<T> = Object? Function(T item);

/// Accumulates offset-based API pages for paged and infinite-scroll views.
///
/// Call [loadNextPage] for the initial load, [loadIfNeeded] while scrolling,
/// and [refresh] to reload from [initialOffset]. Read the latest [items]
/// snapshot when [onChanged] fires. Call [dispose] when leaving the view.
///
/// The next offset advances by [pageSize]. Continuation uses [hasMoreWhen],
/// then [ApiPage.hasMore], then the last known [totalCount]. When those are
/// unavailable, a full page allows another load.
class ApiPager<T> {
  /// Creates a pager. [loader] adapts the target endpoint to offset and limit.
  ApiPager({
    required this.loader,
    this.pageSize = 20,
    this.initialOffset = 0,
    this.preloadThreshold = 0,
    this.onChanged,
    this.cancelInFlight,
    this.hasMoreWhen,
    this.itemKey,
  }) : assert(pageSize > 0),
       assert(initialOffset >= 0),
       assert(preloadThreshold >= 0),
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
    if (preloadThreshold < 0) {
      throw ArgumentError.value(
        preloadThreshold,
        'preloadThreshold',
        'Must not be negative.',
      );
    }
  }

  /// Fetches a page at the requested offset and limit.
  final ApiPageLoader<T> loader;

  /// Requested number of items per page.
  final int pageSize;

  /// Initial offset used by the first load.
  final int initialOffset;

  /// Remaining items at which [loadIfNeeded] starts the next request.
  final int preloadThreshold;

  /// Called when loading state or results change.
  final void Function()? onChanged;

  /// Cancels the active loader request during refresh or disposal.
  final void Function()? cancelInFlight;

  /// Overrides continuation detection using the loaded page and next offset.
  final ApiHasMore<T>? hasMoreWhen;

  /// Enables duplicate removal when a non-null key is returned.
  final ApiItemKey<T>? itemKey;

  final List<T> _items = [];
  List<T>? _itemsSnapshot;
  final Set<Object> _itemKeys = {};
  int _nextOffset;
  int? _totalCount;
  bool _hasMore = true;
  bool _isLoading = false;
  bool _isDisposed = false;
  Object? _error;
  Future<void>? _inFlight;
  int _generation = 0;

  /// Accumulated results, exposed as an immutable snapshot.
  List<T> get items => _itemsSnapshot ??= List<T>.unmodifiable(_items);

  /// The next offset that will be passed to [loader].
  int get nextOffset => _nextOffset;

  /// Total item count when the server returned it.
  int? get totalCount => _totalCount;

  /// Whether another page can be requested.
  bool get hasMore => _hasMore;

  /// Whether a page request is in progress.
  bool get isLoading => _isLoading;

  /// Whether this pager has been permanently disposed.
  bool get isDisposed => _isDisposed;

  /// Whether the first page is being loaded.
  bool get isInitialLoading => _isLoading && _items.isEmpty;

  /// Whether a later page is being loaded.
  bool get isLoadingMore => _isLoading && _items.isNotEmpty;

  /// Most recent loading error, cleared when a request is retried.
  Object? get error => _error;

  /// Requests the next page. Concurrent calls share the same request.
  ///
  /// On failure, [error] is updated and the returned future also completes
  /// with that error so both UI state and imperative callers can handle it.
  Future<void> loadNextPage() {
    if (_isDisposed) return Future<void>.value();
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

  /// Loads another page when the view has at most [preloadThreshold] items
  /// remaining before its end.
  Future<void> loadIfNeeded({required int remainingItems}) {
    if (_isDisposed) return Future<void>.value();
    if (remainingItems < 0) {
      throw ArgumentError.value(
        remainingItems,
        'remainingItems',
        'Must not be negative.',
      );
    }
    if (remainingItems > preloadThreshold) return Future<void>.value();
    return loadNextPage();
  }

  /// Retries the page that most recently failed.
  Future<void> retry() => loadNextPage();

  /// Clears accumulated state and loads the first page again.
  Future<void> refresh() {
    if (_isDisposed) return Future<void>.value();
    _cancelInFlight();
    _generation++;
    _inFlight = null;
    _items.clear();
    _itemsSnapshot = null;
    _itemKeys.clear();
    _nextOffset = initialOffset;
    _totalCount = null;
    _hasMore = true;
    _isLoading = false;
    _error = null;
    onChanged?.call();
    return loadNextPage();
  }

  /// Invalidates an active load and prevents future pages from being applied.
  ///
  /// The loader's underlying network request may continue because cancellation
  /// support depends on the transport used by that loader.
  void dispose() {
    if (_isDisposed) return;
    _cancelInFlight();
    _isDisposed = true;
    _generation++;
    _inFlight = null;
    _isLoading = false;
    onChanged?.call();
  }

  void _cancelInFlight() {
    try {
      cancelInFlight?.call();
    } catch (_) {
      // A cancellation callback must not prevent pager state from updating.
    }
  }

  Future<void> _loadPage(int generation, int offset) async {
    try {
      final page = await loader(offset: offset, limit: pageSize);
      if (generation != _generation) return;

      _itemsSnapshot = null;
      _appendItems(_items, page.items, itemKey, _itemKeys);
      final nextOffset = offset + pageSize;
      _nextOffset = nextOffset;
      _totalCount = page.totalCount ?? _totalCount;
      _hasMore =
          hasMoreWhen?.call(page, nextOffset) ??
          page.hasMore ??
          (_totalCount == null
              ? page.items.length == pageSize
              : nextOffset < _totalCount!);
    } catch (error, stackTrace) {
      if (generation != _generation) return;
      _error = error;
      Error.throwWithStackTrace(error, stackTrace);
    } finally {
      if (generation == _generation) {
        _isLoading = false;
        _inFlight = null;
        onChanged?.call();
      }
    }
  }
}

/// Loads APIs that use one-based page numbers and page sizes.
///
/// Call [loadNextPage] to start loading and [refresh] to reload [initialPage].
/// Each successful load advances [nextPage] by one. Call [dispose] when the
/// view no longer needs the pager.
class ApiPageNumberPager<T> {
  /// Creates a page-number pager.
  ApiPageNumberPager({
    required this.loader,
    this.pageSize = 20,
    this.initialPage = 1,
    this.preloadThreshold = 0,
    this.onChanged,
    this.cancelInFlight,
    this.hasMoreWhen,
    this.itemKey,
  }) : assert(pageSize > 0),
       assert(initialPage > 0),
       assert(preloadThreshold >= 0),
       _pager = ApiPager<T>(
         loader: ({required offset, required limit}) =>
             loader(page: initialPage + offset ~/ pageSize, limit: limit),
         pageSize: pageSize,
         preloadThreshold: preloadThreshold,
         onChanged: onChanged,
         cancelInFlight: cancelInFlight,
         hasMoreWhen: hasMoreWhen,
         itemKey: itemKey,
       ) {
    if (pageSize <= 0) {
      throw ArgumentError.value(pageSize, 'pageSize', 'Must be positive.');
    }
    if (initialPage <= 0) {
      throw ArgumentError.value(
        initialPage,
        'initialPage',
        'Must be positive.',
      );
    }
    if (preloadThreshold < 0) {
      throw ArgumentError.value(
        preloadThreshold,
        'preloadThreshold',
        'Must not be negative.',
      );
    }
  }

  /// Fetches one one-based page.
  final ApiPageNumberLoader<T> loader;

  /// Requested number of items per page.
  final int pageSize;

  /// First page number, usually 1.
  final int initialPage;

  /// Remaining items at which [loadIfNeeded] starts the next request.
  final int preloadThreshold;

  /// Called when loading state or results change.
  final void Function()? onChanged;

  /// Cancels the active loader request during refresh or disposal.
  final void Function()? cancelInFlight;

  /// Overrides continuation detection. The second argument is the cumulative
  /// offset relative to [initialPage], measured in items.
  final ApiHasMore<T>? hasMoreWhen;

  /// Enables duplicate removal when a non-null key is returned.
  final ApiItemKey<T>? itemKey;

  final ApiPager<T> _pager;

  /// Accumulated results, exposed as an immutable snapshot.
  List<T> get items => _pager.items;

  /// The next one-based page number.
  int get nextPage => initialPage + _pager.nextOffset ~/ pageSize;

  /// Total item count when the server returned it.
  int? get totalCount => _pager.totalCount;

  /// Whether another page can be requested.
  bool get hasMore => _pager.hasMore;

  /// Whether a page request is in progress.
  bool get isLoading => _pager.isLoading;

  /// Whether this pager has been permanently disposed.
  bool get isDisposed => _pager.isDisposed;

  /// Whether the first page is being loaded.
  bool get isInitialLoading => _pager.isInitialLoading;

  /// Whether a later page is being loaded.
  bool get isLoadingMore => _pager.isLoadingMore;

  /// Most recent loading error.
  Object? get error => _pager.error;

  /// Requests the next page. Concurrent calls share the same request.
  ///
  /// A request failure sets [error] and completes the returned future with it.
  Future<void> loadNextPage() => _pager.loadNextPage();

  /// Loads another page when the view has at most [preloadThreshold] items
  /// remaining before its end.
  Future<void> loadIfNeeded({required int remainingItems}) =>
      _pager.loadIfNeeded(remainingItems: remainingItems);

  /// Retries the page that most recently failed.
  Future<void> retry() => _pager.retry();

  /// Clears accumulated state and loads [initialPage] again.
  Future<void> refresh() => _pager.refresh();

  /// Invalidates an active load and prevents future pages from being applied.
  void dispose() => _pager.dispose();
}

/// Loads one page using an endpoint-specific cursor.
typedef ApiCursorPageLoader<T, C> = Future<ApiCursorPage<T, C>> Function({
  required C? cursor,
  required int limit,
});

/// A cursor page with an explicit continuation flag.
class ApiCursorPage<T, C> {
  /// Creates a cursor page.
  const ApiCursorPage({
    required this.items,
    required this.hasMore,
    this.nextCursor,
    this.totalCount,
  });

  /// Page items.
  final List<T> items;

  /// Whether another cursor request is available.
  final bool hasMore;

  /// The cursor to send with the next request.
  final C? nextCursor;

  /// Total item count when the endpoint returns it.
  final int? totalCount;
}

/// Accumulates cursor-based API pages for history and infinite-scroll views.
///
/// The loader uses [initialCursor] for the first request and returns the
/// continuation cursor in [ApiCursorPage.nextCursor]. Loading stops when
/// [ApiCursorPage.hasMore] is false or the returned cursor repeats the cursor
/// sent for that page. Call [dispose] when the view no longer needs the pager.
class ApiCursorPager<T, C> {
  /// Creates a cursor pager.
  ApiCursorPager({
    required this.loader,
    this.pageSize = 20,
    this.initialCursor,
    this.preloadThreshold = 0,
    this.onChanged,
    this.cancelInFlight,
    this.itemKey,
  }) : assert(pageSize > 0),
       assert(preloadThreshold >= 0) {
    if (pageSize <= 0) {
      throw ArgumentError.value(pageSize, 'pageSize', 'Must be positive.');
    }
    if (preloadThreshold < 0) {
      throw ArgumentError.value(
        preloadThreshold,
        'preloadThreshold',
        'Must not be negative.',
      );
    }
  }

  /// Fetches a page using the previous page's cursor.
  final ApiCursorPageLoader<T, C> loader;

  /// Requested number of items per page.
  final int pageSize;

  /// Cursor used for the first request.
  final C? initialCursor;

  /// Remaining items at which [loadIfNeeded] starts the next request.
  final int preloadThreshold;

  /// Called when loading state or results change.
  final void Function()? onChanged;

  /// Cancels the active loader request during refresh or disposal.
  final void Function()? cancelInFlight;

  /// Enables duplicate removal when a non-null key is returned.
  final ApiItemKey<T>? itemKey;

  final List<T> _items = [];
  List<T>? _itemsSnapshot;
  final Set<Object> _itemKeys = {};
  C? _nextCursor;
  int? _totalCount;
  bool _hasMore = true;
  bool _isLoading = false;
  bool _isDisposed = false;
  Object? _error;
  Future<void>? _inFlight;
  int _generation = 0;
  bool _started = false;

  /// Accumulated results, exposed as an immutable snapshot.
  List<T> get items => _itemsSnapshot ??= List<T>.unmodifiable(_items);

  /// Cursor that will be passed to the next request.
  C? get nextCursor => _started ? _nextCursor : initialCursor;

  /// Total item count when the server returned it.
  int? get totalCount => _totalCount;

  /// Whether another page can be requested.
  bool get hasMore => _hasMore;

  /// Whether a page request is in progress.
  bool get isLoading => _isLoading;

  /// Whether this pager has been permanently disposed.
  bool get isDisposed => _isDisposed;

  /// Whether the first page is being loaded.
  bool get isInitialLoading => _isLoading && _items.isEmpty;

  /// Whether a later page is being loaded.
  bool get isLoadingMore => _isLoading && _items.isNotEmpty;

  /// Most recent loading error, cleared when a request is retried.
  Object? get error => _error;

  /// Requests the next page. Concurrent calls share the same request.
  ///
  /// A request failure sets [error] and completes the returned future with it.
  Future<void> loadNextPage() {
    if (_isDisposed) return Future<void>.value();
    final currentRequest = _inFlight;
    if (currentRequest != null) return currentRequest;
    if (!_hasMore) return Future<void>.value();

    final generation = _generation;
    final cursor = _started ? _nextCursor : initialCursor;
    _isLoading = true;
    _error = null;
    onChanged?.call();
    final request = Future<void>.microtask(() => _loadPage(generation, cursor));
    _inFlight = request;
    return request;
  }

  /// Loads another page when the view has at most [preloadThreshold] items
  /// remaining before its end.
  Future<void> loadIfNeeded({required int remainingItems}) {
    if (_isDisposed) return Future<void>.value();
    if (remainingItems < 0) {
      throw ArgumentError.value(
        remainingItems,
        'remainingItems',
        'Must not be negative.',
      );
    }
    if (remainingItems > preloadThreshold) return Future<void>.value();
    return loadNextPage();
  }

  /// Retries the page that most recently failed.
  Future<void> retry() => loadNextPage();

  /// Clears accumulated state and loads the first cursor page again.
  Future<void> refresh() {
    if (_isDisposed) return Future<void>.value();
    _cancelInFlight();
    _generation++;
    _inFlight = null;
    _items.clear();
    _itemsSnapshot = null;
    _itemKeys.clear();
    _nextCursor = null;
    _totalCount = null;
    _hasMore = true;
    _isLoading = false;
    _error = null;
    _started = false;
    onChanged?.call();
    return loadNextPage();
  }

  /// Invalidates an active load and prevents future pages from being applied.
  ///
  /// The loader's underlying network request may continue because cancellation
  /// support depends on the transport used by that loader.
  void dispose() {
    if (_isDisposed) return;
    _cancelInFlight();
    _isDisposed = true;
    _generation++;
    _inFlight = null;
    _isLoading = false;
    onChanged?.call();
  }

  void _cancelInFlight() {
    try {
      cancelInFlight?.call();
    } catch (_) {
      // A cancellation callback must not prevent pager state from updating.
    }
  }

  Future<void> _loadPage(int generation, C? cursor) async {
    try {
      final page = await loader(cursor: cursor, limit: pageSize);
      if (generation != _generation) return;

      _itemsSnapshot = null;
      _appendItems(_items, page.items, itemKey, _itemKeys);
      _nextCursor = page.nextCursor;
      _totalCount = page.totalCount ?? _totalCount;
      _hasMore = page.hasMore && page.nextCursor != cursor;
      _started = true;
    } catch (error, stackTrace) {
      if (generation != _generation) return;
      _error = error;
      Error.throwWithStackTrace(error, stackTrace);
    } finally {
      if (generation == _generation) {
        _isLoading = false;
        _inFlight = null;
        onChanged?.call();
      }
    }
  }
}

void _appendItems<T>(
  List<T> destination,
  Iterable<T> incoming,
  ApiItemKey<T>? itemKey,
  Set<Object> knownKeys,
) {
  if (itemKey == null) {
    destination.addAll(incoming);
    return;
  }
  for (final item in incoming) {
    final key = itemKey(item);
    if (key == null || knownKeys.add(key)) destination.add(item);
  }
}

/// Loads one page using a one-based page-number convention.
typedef ApiPageNumberLoader<T> = Future<ApiPage<T>> Function({
  required int page,
  required int limit,
});
