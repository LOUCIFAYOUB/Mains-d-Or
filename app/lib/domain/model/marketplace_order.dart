import 'database_values.dart';

enum OrderStatus {
  pending('en_attente'),
  confirmed('confirmee'),
  preparing('en_preparation'),
  shipped('expediee'),
  delivered('livree'),
  cancelled('annulee');

  const OrderStatus(this.databaseValue);
  final String databaseValue;

  static OrderStatus fromDatabase(String value) => values.firstWhere(
    (status) => status.databaseValue == value,
    orElse: () => throw const FormatException('Unknown order status.'),
  );

  bool allows(OrderStatus next) => switch (this) {
    pending => next == confirmed || next == cancelled,
    confirmed => next == preparing || next == cancelled,
    preparing => next == shipped || next == cancelled,
    shipped => next == delivered,
    delivered || cancelled => false,
  };
}

class DeliveryAddressSnapshot {
  DeliveryAddressSnapshot.fromJson(Map<String, dynamic> json)
    : recipient = json['nom_destinataire'] as String,
      street = json['rue'] as String,
      city = json['ville'] as String,
      postalCode = json['code_postal'] as String?,
      country = json['pays'] as String,
      phone = json['telephone'] as String;

  final String recipient;
  final String street;
  final String city;
  final String? postalCode;
  final String country;
  final String phone;
}

class MarketplaceOrder {
  MarketplaceOrder.fromJson(Map<String, dynamic> json)
    : id = json['id'] as int,
      clientId = json['client_id'] as String,
      boutiqueId = json['boutique_id'] as int,
      total = databaseNumber(json['montant_total']),
      status = OrderStatus.fromDatabase(json['statut'] as String),
      address = DeliveryAddressSnapshot.fromJson(
        json['adresse_livraison'] as Map<String, dynamic>,
      ),
      createdAt = DateTime.parse(json['created_at'] as String),
      updatedAt = DateTime.parse(json['updated_at'] as String);

  final int id;
  final String clientId;
  final int boutiqueId;
  final num total;
  final OrderStatus status;
  final DeliveryAddressSnapshot address;
  final DateTime createdAt;
  final DateTime updatedAt;
}

class OrderItem {
  OrderItem.fromJson(Map<String, dynamic> json)
    : id = json['id'] as int,
      orderId = json['commande_id'] as int,
      productId = json['produit_id'] as int,
      name = json['nom_produit'] as String,
      unitPrice = databaseNumber(json['prix_unitaire']),
      quantity = json['quantite'] as int,
      createdAt = DateTime.parse(json['created_at'] as String);

  final int id;
  final int orderId;
  final int productId;
  final String name;
  final num unitPrice;
  final int quantity;
  final DateTime createdAt;
}

typedef OrderDetails = ({MarketplaceOrder order, List<OrderItem> items});
