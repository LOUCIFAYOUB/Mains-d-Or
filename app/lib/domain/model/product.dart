import 'database_values.dart';

class Product {
  const Product({
    required this.id,
    required this.boutiqueId,
    required this.categoryId,
    required this.name,
    this.description,
    required this.price,
    required this.stock,
    this.imageUrl,
    this.createdAt,
    required this.isActive,
    required this.updatedAt,
  });

  factory Product.fromJson(Map<String, dynamic> json) {
    final createdAt = json['created_at'] as String?;
    return Product(
      id: json['id'] as int,
      boutiqueId: json['boutique_id'] as int,
      categoryId: json['categorie_id'] as int,
      name: json['nom'] as String,
      description: json['description'] as String?,
      price: databaseNumber(json['prix']),
      stock: json['stock'] as int,
      imageUrl: json['image_url'] as String?,
      createdAt: createdAt == null ? null : DateTime.parse(createdAt),
      isActive: json['actif'] as bool,
      updatedAt: DateTime.parse(json['updated_at'] as String),
    );
  }

  final int id;
  final int boutiqueId;
  final int categoryId;
  final String name;
  final String? description;
  final num price;
  final int stock;
  final String? imageUrl;
  final DateTime? createdAt;
  final bool isActive;
  final DateTime updatedAt;
}
