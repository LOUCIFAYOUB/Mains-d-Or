import 'package:supabase_flutter/supabase_flutter.dart';

import '../../domain/model/boutique.dart';
import '../../domain/model/catalogue_query.dart';
import '../../domain/model/product.dart';
import 'boutique_service.dart';
import 'catalogue_query_support.dart';

typedef ProductDetails = ({Product product, Boutique boutique});

class ProductService {
  ProductService(this._client);

  final SupabaseClient _client;

  static const _columns =
      'id, boutique_id, categorie_id, nom, description, prix, stock, '
      'image_url, created_at, actif, updated_at';

  PostgrestFilterBuilder<PostgrestList> _visible(String boutiqueColumns) =>
      _client
          .from('produit')
          .select('$_columns, boutique!inner($boutiqueColumns)')
          .eq('actif', true)
          .eq('boutique.statut', BoutiqueStatus.approved.databaseValue);

  Future<CataloguePage<Product>> getProducts({
    ProductQuery query = const ProductQuery(),
    int? afterId,
    int pageSize = 20,
  }) => readCatalogue(() async {
    validatePageSize(pageSize);
    final min = query.minPrice;
    final max = query.maxPrice;
    if ((min != null && (!min.isFinite || min < 0)) ||
        (max != null && (!max.isFinite || max < 0)) ||
        (min != null && max != null && min > max)) {
      throw CatalogueFailure.invalidPrice;
    }
    final pattern = catalogueSearchPattern(query.keyword);
    final cityPattern = catalogueSearchPattern(query.city, exact: true);
    var request = _visible('id');
    if (pattern != null) request = request.ilike('nom', pattern);
    if (query.categoryId case final id?) {
      request = request.eq('categorie_id', id);
    }
    if (query.boutiqueId case final id?) {
      request = request.eq('boutique_id', id);
    }
    if (min != null) request = request.gte('prix', min);
    if (max != null) request = request.lte('prix', max);
    if (cityPattern != null) {
      request = request.ilike('boutique.ville', cityPattern);
    }
    if (afterId != null) request = request.gt('id', afterId);

    final rows = await request.order('id', ascending: true).limit(pageSize + 1);
    return cataloguePage(rows, pageSize, Product.fromJson);
  });

  Future<CataloguePage<Product>> getProductsForBoutique(
    int boutiqueId, {
    int? afterId,
    int pageSize = 20,
  }) => getProducts(
    query: ProductQuery(boutiqueId: boutiqueId),
    afterId: afterId,
    pageSize: pageSize,
  );

  Future<ProductDetails?> getProductById(int id) => readCatalogue(() async {
    final row = await _visible(BoutiqueService.columns)
        .eq('id', id)
        .maybeSingle();
    return row == null
        ? null
        : (
            product: Product.fromJson(row),
            boutique: Boutique.fromJson(
              row['boutique'] as Map<String, dynamic>,
            ),
          );
  });
}
