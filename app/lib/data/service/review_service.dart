import 'package:supabase_flutter/supabase_flutter.dart';

import '../../domain/model/review.dart';
import '../../domain/model/marketplace_failure.dart';
import 'marketplace_access.dart';

class ReviewService {
  ReviewService(this._client);

  final SupabaseClient _client;

  Future<List<Review>> list(int productId, {int? afterId}) =>
      marketplaceRequest(() async {
        requirePositive(productId);
        var query = _client.from('avis').select().eq('produit_id', productId);
        if (afterId != null) query = query.lt('id', afterId);
        final rows = await query.order('id', ascending: false).limit(20);
        return List.unmodifiable(rows.map(Review.fromJson));
      });

  Future<bool> isEligible(int productId) =>
      userRequest(_client, (userId) async {
        requirePositive(productId);
        return await _client.rpc<bool>(
          'client_a_achete_produit',
          params: {'p_client_id': userId, 'p_produit_id': productId},
        );
      });

  Future<Review> add(int productId, int rating, {String? comment}) =>
      userRequest(_client, (userId) async {
        requirePositive(productId);
        if (rating < 1 || rating > 5) throw MarketplaceFailure.invalidInput;
        final text = comment?.trim();
        final row = await _client
            .from('avis')
            .insert({
              'client_id': userId,
              'produit_id': productId,
              'note': rating,
              'commentaire': text == '' ? null : text,
            })
            .select()
            .single();
        return Review.fromJson(row);
      });
}
