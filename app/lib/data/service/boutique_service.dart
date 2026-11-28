import 'package:supabase_flutter/supabase_flutter.dart';

import '../../domain/model/boutique.dart';
import '../../domain/model/catalogue_query.dart';
import 'catalogue_query_support.dart';

class BoutiqueService {
  BoutiqueService(this._client);

  final SupabaseClient _client;

  static const columns =
      'id, artisan_id, nom, description, ville, logo_url, image_url, '
      'statut, created_at, updated_at';

  PostgrestFilterBuilder<PostgrestList> _approved() => _client
      .from('boutique')
      .select(columns)
      .eq('statut', BoutiqueStatus.approved.databaseValue);

  Future<CataloguePage<Boutique>> getBoutiques({
    String keyword = '',
    int? afterId,
    int pageSize = 20,
  }) => readCatalogue(() async {
    validatePageSize(pageSize);
    final pattern = catalogueSearchPattern(keyword);
    var query = _approved();
    if (pattern != null) query = query.ilike('nom', pattern);
    if (afterId != null) query = query.gt('id', afterId);

    final rows = await query.order('id', ascending: true).limit(pageSize + 1);
    return cataloguePage(rows, pageSize, Boutique.fromJson);
  });

  Future<Boutique?> getBoutiqueById(int id) => readCatalogue(() async {
    final row = await _approved().eq('id', id).maybeSingle();
    return row == null ? null : Boutique.fromJson(row);
  });
}
