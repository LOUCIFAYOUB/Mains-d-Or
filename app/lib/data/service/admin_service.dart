import 'package:supabase_flutter/supabase_flutter.dart';

import '../../domain/model/boutique.dart';
import '../../domain/model/product.dart';
import '../../domain/model/profile.dart';
import 'marketplace_access.dart';

class AdminService {
  AdminService(this._client);

  final SupabaseClient _client;

  Future<List<Boutique>> pendingBoutiques({int? afterId}) => _admin(() async {
    var query = _client
        .from('boutique')
        .select()
        .eq('statut', BoutiqueStatus.pending.databaseValue);
    if (afterId != null) query = query.gt('id', afterId);
    final rows = await query.order('id', ascending: true).limit(20);
    return List.unmodifiable(rows.map(Boutique.fromJson));
  });

  Future<Boutique?> boutiqueDetails(int id) => _admin(() async {
    requirePositive(id);
    final row = await _client
        .from('boutique')
        .select()
        .eq('id', id)
        .maybeSingle();
    return row == null ? null : Boutique.fromJson(row);
  });

  Future<List<Product>> products({int? afterId}) => _admin(() async {
    var query = _client.from('produit').select();
    if (afterId != null) query = query.gt('id', afterId);
    final rows = await query.order('id', ascending: true).limit(20);
    return List.unmodifiable(rows.map(Product.fromJson));
  });

  Future<void> approve(int id) => _decide(id, BoutiqueStatus.approved);
  Future<void> refuse(int id) => _decide(id, BoutiqueStatus.refused);

  Future<void> _decide(int id, BoutiqueStatus status) => _admin(() async {
    requirePositive(id);
    await _client.rpc<void>(
      'traiter_boutique',
      params: {'p_boutique_id': id, 'p_statut': status.databaseValue},
    );
  });

  Future<T> _admin<T>(Future<T> Function() request) =>
      userRequest(_client, (_) => request(), role: UserRole.admin);
}
