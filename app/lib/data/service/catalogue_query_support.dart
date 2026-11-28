import '../../domain/model/catalogue_query.dart';

void validatePageSize(int pageSize) {
  if (pageSize < 1 || pageSize > 100) throw CatalogueFailure.invalidPageSize;
}

String? catalogueSearchPattern(String input, {bool exact = false}) {
  final value = input.trim();
  if (value.isEmpty) return null;
  // PostgREST also treats asterisks as LIKE wildcards.
  if (value.contains('*') || value.contains('\u0000')) {
    throw CatalogueFailure.invalidSearch;
  }
  final literal = value
      .replaceAll(r'\', r'\\')
      .replaceAll('%', r'\%')
      .replaceAll('_', r'\_');
  return exact ? literal : '%$literal%';
}

CataloguePage<T> cataloguePage<T>(
  List<Map<String, dynamic>> rows,
  int pageSize,
  T Function(Map<String, dynamic>) fromJson,
) => CataloguePage(
  rows.take(pageSize).map(fromJson),
  nextAfterId: rows.length > pageSize ? rows[pageSize - 1]['id'] as int : null,
);

Future<T> readCatalogue<T>(Future<T> Function() read) async {
  try {
    return await read();
  } on CatalogueFailure {
    rethrow;
  } on Exception {
    throw CatalogueFailure.unavailable;
  } on TypeError {
    throw CatalogueFailure.unavailable;
  } on ArgumentError {
    throw CatalogueFailure.unavailable;
  }
}
