import 'package:supabase_flutter/supabase_flutter.dart';

import '../../domain/model/category.dart';
import 'catalogue_query_support.dart';

class CategoryService {
  CategoryService(this._client);

  final SupabaseClient _client;

  Future<List<Category>> getCategories() => readCatalogue(() async {
    final rows = await _client
        .from('categorie')
        .select('id, nom, description, image_url, created_at')
        .order('nom', ascending: true)
        .order('id', ascending: true);
    return List.unmodifiable(rows.map(Category.fromJson));
  });
}
