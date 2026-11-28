import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:main_dor/domain/model/catalogue_query.dart';
import 'package:main_dor/presentation/catalogue/catalogue_cubit.dart';

void main() {
  test('moves from initial and loading to empty, then loaded', () async {
    final pending = Completer<CataloguePage<int>>();
    final cubit = CatalogueCubit<int, String>(
      '',
      (query, _) =>
          query.isEmpty ? pending.future : Future.value(CataloguePage([1])),
    );
    addTearDown(cubit.close);

    expect(cubit.state.status, CatalogueStatus.initial);
    final load = cubit.load();
    expect(cubit.state.status, CatalogueStatus.loading);
    pending.complete(CataloguePage([]));
    await load;
    expect(cubit.state.status, CatalogueStatus.empty);

    await cubit.setQuery('clay');
    expect(cubit.state.status, CatalogueStatus.loaded);
    expect(cubit.state.items, [1]);
  });

  test('retries an initial failure with the same query', () async {
    final queries = <String>[];
    final cubit = CatalogueCubit<int, String>('', (query, _) async {
      queries.add(query);
      if (queries.length == 1) throw Exception('Internal error');
      return CataloguePage([1]);
    });
    addTearDown(cubit.close);

    await cubit.setQuery('clay');
    expect(cubit.state.status, CatalogueStatus.error);
    expect(cubit.state.failure, CatalogueFailure.unavailable);
    await cubit.retry();
    expect(queries, ['clay', 'clay']);
    expect(cubit.state.status, CatalogueStatus.loaded);
  });

  test(
    'prevents overlapping loads and retries the same cursor after failure',
    () async {
      final pending = Completer<CataloguePage<int>>();
      final cursors = <int?>[];
      final cubit = CatalogueCubit<int, String>('', (_, cursor) async {
        cursors.add(cursor);
        if (cursor == null) return CataloguePage([2], nextAfterId: 2);
        if (cursors.length == 2) return pending.future;
        return CataloguePage([4]);
      });
      addTearDown(cubit.close);

      await cubit.load();
      final more = cubit.loadMore();
      expect(cubit.state.isLoadingMore, isTrue);
      await cubit.loadMore();
      expect(cursors, [null, 2]);

      pending.completeError(CatalogueFailure.unavailable);
      await more;
      expect(cubit.state.items, [2]);
      expect(cubit.state.failure, CatalogueFailure.unavailable);
      await cubit.retry();
      await cubit.loadMore();
      expect(cursors, [null, 2, 2]);
      expect(cubit.state.items, [2, 4]);
      expect(cubit.state.hasMore, isFalse);
    },
  );

  test('new search ignores stale results from a previous search', () async {
    final pending = Completer<CataloguePage<int>>();
    final cubit = CatalogueCubit<int, String>('', (query, _) async {
      if (query == 'old') return pending.future;
      return CataloguePage([20]);
    });
    addTearDown(cubit.close);

    final old = cubit.setQuery('old');
    await cubit.setQuery('new');
    pending.complete(CataloguePage([10], nextAfterId: 10));
    await old;
    expect(cubit.state.items, [20]);
    expect(cubit.state.hasMore, isFalse);
  });

  test('new search ignores failure from a previous page request', () async {
    final pending = Completer<CataloguePage<int>>();
    final cubit = CatalogueCubit<int, String>('', (query, cursor) async {
      if (cursor != null) return pending.future;
      return query.isEmpty
          ? CataloguePage([1], nextAfterId: 1)
          : CataloguePage([20]);
    });
    addTearDown(cubit.close);

    await cubit.load();
    final more = cubit.loadMore();
    await cubit.setQuery('new');
    pending.completeError(CatalogueFailure.unavailable);
    await more;
    expect(cubit.state.items, [20]);
    expect(cubit.state.failure, isNull);
  });
}
