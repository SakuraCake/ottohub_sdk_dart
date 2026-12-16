import 'dart:async';

import 'package:ottohub_sdk_dart/ottohub_sdk_dart.dart';
import 'package:test/test.dart';

void main() {
  group('ApiPager', () {
    test(
      'loads and accumulates offset pages until the total is reached',
      () async {
        final offsets = <int>[];
        final pager = ApiPager<int>(
          pageSize: 2,
          loader: ({required offset, required limit}) async {
            offsets.add(offset);
            return ApiPage<int>(
              items: offset == 0 ? [1, 2] : [3],
              totalCount: 3,
            );
          },
        );

        await pager.loadNextPage();
        expect(pager.items, [1, 2]);
        expect(pager.hasMore, isTrue);
        await pager.loadNextPage();

        expect(offsets, [0, 2]);
        expect(pager.items, [1, 2, 3]);
        expect(pager.totalCount, 3);
        expect(pager.hasMore, isFalse);
        expect(pager.nextOffset, 4);
      },
    );

    test('shares in-flight loads and stops after a short page', () async {
      final completer = Completer<ApiPage<int>>();
      var requests = 0;
      final pager = ApiPager<int>(
        pageSize: 3,
        loader: ({required offset, required limit}) {
          requests++;
          return completer.future;
        },
      );

      final firstLoad = pager.loadNextPage();
      final concurrentLoad = pager.loadNextPage();
      expect(identical(firstLoad, concurrentLoad), isTrue);
      await Future<void>.delayed(Duration.zero);
      expect(requests, 1);

      completer.complete(const ApiPage<int>(items: [1, 2]));
      await firstLoad;

      expect(pager.items, [1, 2]);
      expect(pager.hasMore, isFalse);
      expect(pager.isLoading, isFalse);
    });

    test(
      'stores load errors, rethrows them, and retries same offset',
      () async {
        var requests = 0;
        final pager = ApiPager<int>(
          pageSize: 2,
          loader: ({required offset, required limit}) async {
            requests++;
            if (requests == 1) throw StateError('temporary failure');
            return const ApiPage<int>(items: [1]);
          },
        );

        await expectLater(pager.loadNextPage(), throwsA(isA<StateError>()));
        expect(pager.error, isA<StateError>());
        expect(pager.nextOffset, 0);

        await pager.loadNextPage();
        expect(pager.error, isNull);
        expect(pager.items, [1]);
        expect(pager.hasMore, isFalse);
      },
    );

    test('deduplicates items and preloads at a threshold', () async {
      var requests = 0;
      final pager = ApiPager<int>(
        pageSize: 2,
        preloadThreshold: 1,
        itemKey: (item) => item,
        loader: ({required offset, required limit}) async {
          requests++;
          return ApiPage<int>(
            items: requests == 1 ? [1, 2] : [2, 3],
            totalCount: 3,
          );
        },
      );

      await pager.loadIfNeeded(remainingItems: 2);
      expect(requests, 0);
      await pager.loadIfNeeded(remainingItems: 1);
      expect(pager.items, [1, 2]);
      await pager.loadNextPage();
      expect(pager.items, [1, 2, 3]);
    });

    test('supports one-based page-number APIs', () async {
      final pages = <int>[];
      final pager = ApiPageNumberPager<int>(
        pageSize: 2,
        loader: ({required page, required limit}) async {
          pages.add(page);
          return ApiPage<int>(items: page == 1 ? [1, 2] : [3], totalCount: 3);
        },
      );

      await pager.loadNextPage();
      await pager.loadNextPage();
      expect(pages, [1, 2]);
      expect(pager.items, [1, 2, 3]);
      expect(pager.nextPage, 3);
    });

    test('supports cursor APIs and refreshes the cursor', () async {
      final cursors = <String?>[];
      final pager = ApiCursorPager<int, String>(
        pageSize: 2,
        loader: ({required cursor, required limit}) async {
          cursors.add(cursor);
          if (cursor == null) {
            return const ApiCursorPage<int, String>(
              items: [1, 2],
              hasMore: true,
              nextCursor: 'c1',
            );
          }
          return const ApiCursorPage<int, String>(items: [3], hasMore: false);
        },
      );

      await pager.loadNextPage();
      await pager.loadNextPage();
      expect(cursors, [null, 'c1']);
      expect(pager.items, [1, 2, 3]);
      await pager.refresh();
      expect(cursors, [null, 'c1', null]);
    });

    test('refresh resets accumulated pages and notifies the view', () async {
      var notifications = 0;
      var requests = 0;
      final pager = ApiPager<int>(
        pageSize: 1,
        onChanged: () => notifications++,
        loader: ({required offset, required limit}) async {
          requests++;
          return ApiPage<int>(items: [requests], totalCount: 1);
        },
      );

      await pager.loadNextPage();
      final loadedSnapshot = pager.items;
      expect(identical(loadedSnapshot, pager.items), isTrue);
      await pager.refresh();

      expect(pager.items, [2]);
      expect(loadedSnapshot, [1]);
      expect(identical(loadedSnapshot, pager.items), isFalse);
      expect(identical(pager.items, pager.items), isTrue);
      expect(pager.nextOffset, 1);
      expect(notifications, 5);
    });

    test('ignores a stale page that completes after refresh', () async {
      final oldPage = Completer<ApiPage<int>>();
      var requests = 0;
      final pager = ApiPager<int>(
        pageSize: 1,
        loader: ({required offset, required limit}) {
          requests++;
          if (requests == 1) return oldPage.future;
          return Future.value(const ApiPage<int>(items: [2], totalCount: 1));
        },
      );

      final oldRequest = pager.loadNextPage();
      await Future<void>.delayed(Duration.zero);
      await pager.refresh();
      oldPage.complete(const ApiPage<int>(items: [1], totalCount: 1));
      await oldRequest;

      expect(pager.items, [2]);
      expect(pager.isLoading, isFalse);
    });

    test('dispose ignores in-flight results and rejects later loads', () async {
      final pendingPage = Completer<ApiPage<int>>();
      var requests = 0;
      final pager = ApiPager<int>(
        loader: ({required offset, required limit}) {
          requests++;
          return pendingPage.future;
        },
      );

      final load = pager.loadNextPage();
      await Future<void>.delayed(Duration.zero);
      pager.dispose();
      pendingPage.complete(const ApiPage<int>(items: [1]));
      await load;
      await pager.refresh();

      expect(pager.isDisposed, isTrue);
      expect(pager.isLoading, isFalse);
      expect(pager.items, isEmpty);
      expect(requests, 1);
    });

    test(
      'refresh and dispose call the active request cancellation hook',
      () async {
        final pendingPage = Completer<ApiPage<int>>();
        var cancellations = 0;
        final pager = ApiPager<int>(
          loader: ({required offset, required limit}) => pendingPage.future,
          cancelInFlight: () => cancellations++,
        );

        final firstLoad = pager.loadNextPage();
        await Future<void>.delayed(Duration.zero);
        final refresh = pager.refresh();
        await Future<void>.delayed(Duration.zero);
        pager.dispose();
        pendingPage.complete(const ApiPage<int>(items: [1]));
        await Future.wait([firstLoad, refresh]);

        expect(cancellations, 2);
        expect(pager.items, isEmpty);
      },
    );

    test('page-number pager exposes disposal', () async {
      final pager = ApiPageNumberPager<int>(
        loader: ({required page, required limit}) async =>
            const ApiPage<int>(items: [1]),
      );

      pager.dispose();
      await pager.loadNextPage();

      expect(pager.isDisposed, isTrue);
      expect(pager.items, isEmpty);
    });

    test('cursor pager exposes disposal', () async {
      final pager = ApiCursorPager<int, String>(
        loader: ({required cursor, required limit}) async =>
            const ApiCursorPage<int, String>(items: [], hasMore: false),
      );

      pager.dispose();
      await pager.loadNextPage();

      expect(pager.isDisposed, isTrue);
      expect(pager.items, isEmpty);
    });
  });
}
