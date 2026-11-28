import 'package:supabase_flutter/supabase_flutter.dart';

import '../../domain/model/boutique.dart';
import '../../domain/model/marketplace_failure.dart';
import '../../domain/model/product.dart';
import '../../domain/model/profile.dart';
import 'marketplace_access.dart';

typedef ArtisanDashboard = ({int orderCount, List<Product> lowStock});

class ArtisanService {
  ArtisanService(
    this._client, {
    this.canEditBoutique = false,
    this.canEditProducts = false,
    this.canChangeAvailability = false,
    this.canChangeStock = false,
  });

  final SupabaseClient _client;
  final bool canEditBoutique;
  final bool canEditProducts;
  final bool canChangeAvailability;
  final bool canChangeStock;

  Future<Boutique?> boutique() => _artisan((userId) async {
    final row = await _client
        .from('boutique')
        .select()
        .eq('artisan_id', userId)
        .maybeSingle();
    return row == null ? null : Boutique.fromJson(row);
  });

  Future<Boutique> requestBoutique({
    required String name,
    required String city,
    String? description,
  }) => _artisan((userId) async {
    final row = await _client
        .from('boutique')
        .insert({
          ..._shopFields(name, city, description),
          'artisan_id': userId,
          'statut': BoutiqueStatus.pending.databaseValue,
        })
        .select()
        .single();
    return Boutique.fromJson(row);
  });

  Future<Boutique> editBoutique({
    required int id,
    required String name,
    required String city,
    String? description,
  }) => _artisan((userId) async {
    if (!canEditBoutique) throw MarketplaceFailure.contractRequired;
    requirePositive(id);
    final row = await _client
        .from('boutique')
        .update(_shopFields(name, city, description))
        .eq('id', id)
        .eq('artisan_id', userId)
        .select();
    return Boutique.fromJson(requireRow(row.singleOrNull));
  });

  Future<List<Product>> products(int boutiqueId, {int? afterId}) => _artisan((
    userId,
  ) async {
    await _shop(boutiqueId, userId);
    var query = _client.from('produit').select().eq('boutique_id', boutiqueId);
    if (afterId != null) query = query.gt('id', afterId);
    final rows = await query.order('id', ascending: true).limit(20);
    return List.unmodifiable(rows.map(Product.fromJson));
  });

  Future<Product> addProduct({
    required int boutiqueId,
    required int categoryId,
    required String name,
    required num price,
    required int stock,
    String? description,
  }) => _artisan((userId) async {
    if (stock < 0) throw MarketplaceFailure.invalidInput;
    final payload = _productFields(categoryId, name, price, description);
    await _shop(boutiqueId, userId, approved: true);
    final row = await _client
        .from('produit')
        .insert({...payload, 'boutique_id': boutiqueId, 'stock': stock})
        .select()
        .single();
    return Product.fromJson(row);
  });

  Future<Product> editProduct({
    required int id,
    required int boutiqueId,
    required int categoryId,
    required String name,
    required num price,
    String? description,
  }) => _editProduct(
    id,
    boutiqueId,
    canEditProducts,
    () => _productFields(categoryId, name, price, description),
  );

  Future<Product> setAvailability(int id, int boutiqueId, bool active) =>
      _editProduct(
        id,
        boutiqueId,
        canChangeAvailability,
        () => {'actif': active},
      );

  Future<Product> setStock(int id, int boutiqueId, int stock) =>
      _editProduct(id, boutiqueId, canChangeStock, () {
        if (stock < 0) throw MarketplaceFailure.invalidInput;
        return {'stock': stock};
      });

  Future<ArtisanDashboard> dashboard(
    int boutiqueId, {
    int lowStockThreshold = 5,
  }) => _artisan((userId) async {
    if (lowStockThreshold < 0) throw MarketplaceFailure.invalidInput;
    await _shop(boutiqueId, userId);
    final orders = await _client
        .from('commande')
        .select('id')
        .eq('boutique_id', boutiqueId)
        .limit(1)
        .count();
    final lowStock = await _client
        .from('produit')
        .select()
        .eq('boutique_id', boutiqueId)
        .eq('actif', true)
        .lte('stock', lowStockThreshold)
        .order('stock', ascending: true)
        .order('id', ascending: true)
        .limit(20);
    return (
      orderCount: orders.count,
      lowStock: List<Product>.unmodifiable(lowStock.map(Product.fromJson)),
    );
  });

  Future<T> _artisan<T>(Future<T> Function(String) request) =>
      userRequest(_client, request, role: UserRole.artisan);

  Future<void> _shop(int id, String userId, {bool approved = false}) async {
    requirePositive(id);
    final row = await _client
        .from('boutique')
        .select('statut')
        .eq('id', id)
        .eq('artisan_id', userId)
        .maybeSingle();
    final shop = requireRow(row);
    if (_client.auth.currentUser?.id != userId) {
      throw MarketplaceFailure.unauthenticated;
    }
    if (approved && shop['statut'] != BoutiqueStatus.approved.databaseValue) {
      throw MarketplaceFailure.forbidden;
    }
  }

  Future<Product> _editProduct(
    int id,
    int boutiqueId,
    bool enabled,
    Map<String, dynamic> Function() fields,
  ) => _artisan((userId) async {
    if (!enabled) throw MarketplaceFailure.contractRequired;
    requirePositive(id);
    final payload = fields();
    await _shop(boutiqueId, userId, approved: true);
    final row = await _client
        .from('produit')
        .update(payload)
        .eq('id', id)
        .eq('boutique_id', boutiqueId)
        .select();
    return Product.fromJson(requireRow(row.singleOrNull));
  });

  Map<String, dynamic> _shopFields(
    String name,
    String city,
    String? description,
  ) {
    if (name.trim().isEmpty || city.trim().isEmpty) {
      throw MarketplaceFailure.invalidInput;
    }
    return {
      'nom': name.trim(),
      'ville': city.trim(),
      'description': description?.trim(),
    };
  }

  Map<String, dynamic> _productFields(
    int categoryId,
    String name,
    num price,
    String? description,
  ) {
    requirePositive(categoryId);
    if (name.trim().isEmpty || !price.isFinite || price <= 0) {
      throw MarketplaceFailure.invalidInput;
    }
    return {
      'categorie_id': categoryId,
      'nom': name.trim(),
      'prix': price,
      'description': description?.trim(),
    };
  }
}
