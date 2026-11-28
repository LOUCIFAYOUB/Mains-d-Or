class ProductQuery {
  const ProductQuery({
    this.keyword = '',
    this.categoryId,
    this.minPrice,
    this.maxPrice,
    this.city = '',
    this.boutiqueId,
  });

  final String keyword;
  final int? categoryId;
  final num? minPrice;
  final num? maxPrice;
  final String city;
  final int? boutiqueId;
}

class CataloguePage<T> {
  CataloguePage(Iterable<T> items, {this.nextAfterId})
    : items = List.unmodifiable(items);

  final List<T> items;

  /// Pass this cursor to fetch the next page. Null marks the end.
  final int? nextAfterId;
}

enum CatalogueFailure implements Exception {
  invalidPageSize('Choose a page size between 1 and 100.'),
  invalidSearch('Remove asterisks or invalid characters from the search.'),
  invalidPrice(
    'Enter non-negative prices with the minimum at most the maximum.',
  ),
  unavailable('Could not load the catalogue. Try again.');

  const CatalogueFailure(this.message);

  final String message;
}
