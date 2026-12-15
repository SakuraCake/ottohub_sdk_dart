import 'dart:async';

import 'package:ottohub_dart_api/ottohub_dart_api.dart';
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

    test('stores load errors and retries from the same offset', () async {
      var requests = 0;
      final pager = ApiPager<int>(
        pageSize: 2,
        loader: ({required offset, required limit}) async {
          requests++;
          if (requests == 1) throw StateError('temporary failure');
          return const ApiPage<int>(items: [1]);
        },
      );

      await pager.loadNextPage();
      expect(pager.error, isA<StateError>());
      expect(pager.nextOffset, 0);

      await pager.loadNextPage();
      expect(pager.error, isNull);
      expect(pager.items, [1]);
      expect(pager.hasMore, isFalse);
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
      await pager.refresh();

      expect(pager.items, [2]);
      expect(pager.nextOffset, 1);
      expect(notifications, 5);
    });
  });
}
