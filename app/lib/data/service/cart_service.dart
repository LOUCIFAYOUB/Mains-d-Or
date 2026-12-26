import 'package:supabase_flutter/supabase_flutter.dart';

import '../../domain/model/cart.dart';
import 'marketplace_access.dart';

class CartService {
  CartService(this._client);

  final SupabaseClient _client;

  Future<Cart?> getCart() => userRequest(_client, (userId) async {
    final row = await _client
        .from('panier')
        .select('*, ligne_panier(*, produit(id,nom,prix,stock,actif))')
        .eq('client_id', userId)
        .order('id', ascending: true, referencedTable: 'ligne_panier')
        .maybeSingle();
    if (row == null) return Cart.empty(userId);
    final lines = row['ligne_panier'] as List<dynamic>;
    return Cart.fromJson(
      row,
      lines.map((line) => CartItem.fromJson(line as Map<String, dynamic>)),
    );
  });

  Future<void> add(int productId, int quantity) =>
      _change('ajouter_au_panier', productId, quantity);

  Future<void> setQuantity(int productId, int quantity) =>
      _change('modifier_quantite_panier', productId, quantity);

  Future<void> remove(int productId) =>
      _change('supprimer_du_panier', productId);

  Future<void> _change(String function, int productId, [int? quantity]) =>
      userRequest(_client, (_) async {
        requirePositive(productId);
        if (quantity != null) requirePositive(quantity);
        await _client.rpc<void>(
          function,
          params: {'p_produit_id': productId, 'p_quantite': ?quantity},
        );
      });
}
