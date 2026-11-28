class Category {
  const Category({
    required this.id,
    required this.name,
    this.description,
    this.imageUrl,
    required this.createdAt,
  });

  factory Category.fromJson(Map<String, dynamic> json) => Category(
    id: json['id'] as int,
    name: json['nom'] as String,
    description: json['description'] as String?,
    imageUrl: json['image_url'] as String?,
    createdAt: DateTime.parse(json['created_at'] as String),
  );

  final int id;
  final String name;
  final String? description;
  final String? imageUrl;
  final DateTime createdAt;
}
