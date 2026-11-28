import 'package:flutter_bloc/flutter_bloc.dart';

import '../../data/service/boutique_service.dart';
import '../../data/service/product_service.dart';
import '../../domain/model/boutique.dart';
import '../../domain/model/catalogue_query.dart';
import '../../domain/model/product.dart';

enum CatalogueStatus { initial, loading, loaded, empty, error }

class CatalogueState<T> {
  const CatalogueState({
    this.status = CatalogueStatus.initial,
    this.items = const [],
    this.nextAfterId,
    this.isLoadingMore = false,
    this.failure,
  });

  final CatalogueStatus status;
  final List<T> items;
  final int? nextAfterId;
  final bool isLoadingMore;
  final CatalogueFailure? failure;

  bool get hasMore => nextAfterId != null;
}

/// Shares cursor loading, retry and stale-response handling across the lists.
class CatalogueCubit<T, Q> extends Cubit<CatalogueState<T>> {
  CatalogueCubit(this._query, this._fetch) : super(CatalogueState<T>());

  Q _query;
  final Future<CataloguePage<T>> Function(Q, int?) _fetch;
  int _generation = 0;

  Future<void> load() => _request();

  Future<void> setQuery(Q query) {
    _query = query;
    return load();
  }

  Future<void> loadMore() async {
    final cursor = state.nextAfterId;
    if (cursor == null || state.isLoadingMore) return;
    await _request(afterId: cursor);
  }

  Future<void> retry() async {
    if (state.failure == null) return;
    if (state.status == CatalogueStatus.error) {
      await load();
    } else {
      await loadMore();
    }
  }

  Future<void> _request({int? afterId}) async {
    if (isClosed) return;
    final generation = ++_generation;
    final existing = afterId == null ? <T>[] : state.items;
    emit(
      CatalogueState(
        status: afterId == null
            ? CatalogueStatus.loading
            : CatalogueStatus.loaded,
        items: existing,
        nextAfterId: afterId,
        isLoadingMore: afterId != null,
      ),
    );

    try {
      final page = await _fetch(_query, afterId);
      if (isClosed || generation != _generation) return;
      final items = List<T>.unmodifiable([...existing, ...page.items]);
      emit(
        CatalogueState(
          status: items.isEmpty
              ? CatalogueStatus.empty
              : CatalogueStatus.loaded,
          items: items,
          nextAfterId: page.nextAfterId,
        ),
      );
    } on CatalogueFailure catch (failure) {
      _showFailure(generation, existing, afterId, failure);
    } on Exception {
      _showFailure(generation, existing, afterId, CatalogueFailure.unavailable);
    }
  }

  void _showFailure(
    int generation,
    List<T> items,
    int? afterId,
    CatalogueFailure failure,
  ) {
    if (isClosed || generation != _generation) return;
    emit(
      CatalogueState(
        status: afterId == null
            ? CatalogueStatus.error
            : CatalogueStatus.loaded,
        items: items,
        nextAfterId: afterId,
        failure: failure,
      ),
    );
  }
}

class ProductCatalogueCubit extends CatalogueCubit<Product, ProductQuery> {
  ProductCatalogueCubit(
    ProductService service, {
    ProductQuery query = const ProductQuery(),
    int pageSize = 20,
  }) : super(
         query,
         (query, cursor) => service.getProducts(
           query: query,
           afterId: cursor,
           pageSize: pageSize,
         ),
       );
}

class BoutiqueCatalogueCubit extends CatalogueCubit<Boutique, String> {
  BoutiqueCatalogueCubit(BoutiqueService service, {int pageSize = 20})
    : super(
        '',
        (keyword, cursor) => service.getBoutiques(
          keyword: keyword,
          afterId: cursor,
          pageSize: pageSize,
        ),
      );
}
