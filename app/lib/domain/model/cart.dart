import 'database_values.dart';

class CartProduct {
  CartProduct.fromJson(Map<String, dynamic> json)
    : id = json['id'] as int,
      name = json['nom'] as String,
      price = databaseNumber(json['prix']),
      stock = json['stock'] as int,
      active = json['actif'] as bool;

  final int id;
  final String name;
  final num price;
  final int stock;
  final bool active;
}

class CartItem {
  CartItem.fromJson(Map<String, dynamic> json)
    : id = json['id'] as int,
      cartId = json['panier_id'] as int,
      productId = json['produit_id'] as int,
      quantity = json['quantite'] as int,
      product = switch (json['produit']) {
        final Map<String, dynamic> product => CartProduct.fromJson(product),
        null => null,
        _ => throw const FormatException('Invalid cart product.'),
      },
      createdAt = DateTime.parse(json['created_at'] as String),
      updatedAt = DateTime.parse(json['updated_at'] as String);

  final int id;
  final int cartId;
  final int productId;
  final int quantity;
  final CartProduct? product;
  final DateTime createdAt;
  final DateTime updatedAt;

  bool get isAvailable => product?.active == true && quantity <= product!.stock;
  num? get subtotal => product == null ? null : product!.price * quantity;
}

class Cart {
  const Cart.empty(this.clientId)
    : id = null,
      createdAt = null,
      updatedAt = null,
      items = const [];

  Cart.fromJson(Map<String, dynamic> json, Iterable<CartItem> items)
    : id = json['id'] as int,
      clientId = json['client_id'] as String,
      createdAt = DateTime.parse(json['created_at'] as String),
      updatedAt = DateTime.parse(json['updated_at'] as String),
      items = List.unmodifiable(items);

  final int? id;
  final String clientId;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final List<CartItem> items;

  /// Current price estimate. A missing price makes the total unknown.
  num? get estimatedTotal {
    num total = 0;
    for (final item in items) {
      final subtotal = item.subtotal;
      if (subtotal == null) return null;
      total += subtotal;
    }
    return total;
  }
}
