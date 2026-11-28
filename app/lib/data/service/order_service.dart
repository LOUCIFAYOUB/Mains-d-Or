import 'package:supabase_flutter/supabase_flutter.dart';

import '../../domain/model/marketplace_failure.dart';
import '../../domain/model/marketplace_order.dart';
import '../../domain/model/profile.dart';
import 'marketplace_access.dart';

class OrderService {
  OrderService(this._client);

  final SupabaseClient _client;

  Future<List<MarketplaceOrder>> history({int? afterId}) => userRequest(
    _client,
    (userId) => _list(
      _client.from('commande').select().eq('client_id', userId),
      afterId,
    ),
  );

  Future<List<MarketplaceOrder>> received(int boutiqueId, {int? afterId}) =>
      userRequest(_client, (userId) async {
        await _requireOwnedBoutique(boutiqueId, userId);
        return _list(
          _client.from('commande').select().eq('boutique_id', boutiqueId),
          afterId,
        );
      }, role: UserRole.artisan);

  Future<List<MarketplaceOrder>> supervise({int? afterId}) => userRequest(
    _client,
    (_) => _list(_client.from('commande').select(), afterId),
    role: UserRole.admin,
  );

  Future<OrderDetails?> details(int id) => userRequest(
    _client,
    (userId) => _details(_orderDetails(id).eq('client_id', userId)),
  );

  Future<OrderDetails?> receivedDetails(int boutiqueId, int id) =>
      userRequest(_client, (userId) async {
        await _requireOwnedBoutique(boutiqueId, userId);
        return _details(_orderDetails(id).eq('boutique_id', boutiqueId));
      }, role: UserRole.artisan);

  Future<OrderDetails?> superviseDetails(int id) => userRequest(
    _client,
    (_) => _details(_orderDetails(id)),
    role: UserRole.admin,
  );

  Future<void> checkout(int addressId) => userRequest(_client, (_) async {
    requirePositive(addressId);
    await _client.rpc<void>(
      'valider_panier',
      params: {'p_adresse_id': addressId},
    );
  });

  Future<void> changeStatus(
    MarketplaceOrder order,
    OrderStatus next, {
    required UserRole role,
  }) async => userRequest(
    _client,
    (_) async {
      if (!order.status.allows(next)) {
        throw MarketplaceFailure.invalidTransition;
      }
      requirePositive(order.id);
      await _client.rpc<void>(
        'changer_statut_commande',
        params: {
          'p_commande_id': order.id,
          'p_nouveau_statut': next.databaseValue,
        },
      );
    },
    role: switch (role) {
      UserRole.artisan || UserRole.admin => role,
      _ => throw MarketplaceFailure.forbidden,
    },
  );

  Future<void> _requireOwnedBoutique(int boutiqueId, String userId) async {
    final shop = await _client
        .from('boutique')
        .select('id')
        .eq('id', boutiqueId)
        .eq('artisan_id', userId)
        .maybeSingle();
    requireRow(shop);
  }

  Future<List<MarketplaceOrder>> _list(
    PostgrestFilterBuilder<PostgrestList> query,
    int? afterId,
  ) async {
    if (afterId != null) query = query.lt('id', afterId);
    final rows = await query.order('id', ascending: false).limit(20);
    return List.unmodifiable(rows.map(MarketplaceOrder.fromJson));
  }

  PostgrestFilterBuilder<PostgrestList> _orderDetails(int id) {
    requirePositive(id);
    return _client.from('commande').select('*, ligne_commande(*)').eq('id', id);
  }

  Future<OrderDetails?> _details(
    PostgrestFilterBuilder<PostgrestList> query,
  ) async {
    final row = await query
        .order('id', ascending: true, referencedTable: 'ligne_commande')
        .maybeSingle();
    if (row == null) return null;
    final items = row['ligne_commande'] as List<dynamic>;
    return (
      order: MarketplaceOrder.fromJson(row),
      items: List<OrderItem>.unmodifiable(
        items.map((item) => OrderItem.fromJson(item as Map<String, dynamic>)),
      ),
    );
  }
}
