enum BoutiqueStatus {
  pending('en_attente'),
  approved('approuvee'),
  refused('refusee');

  const BoutiqueStatus(this.databaseValue);

  final String databaseValue;

  static BoutiqueStatus fromDatabase(String value) => values.firstWhere(
    (status) => status.databaseValue == value,
    orElse: () => throw const FormatException('Invalid boutique status.'),
  );
}

class Boutique {
  const Boutique({
    required this.id,
    required this.artisanId,
    required this.name,
    this.description,
    required this.city,
    this.logoUrl,
    this.imageUrl,
    required this.status,
    required this.createdAt,
    required this.updatedAt,
  });

  factory Boutique.fromJson(Map<String, dynamic> json) => Boutique(
    id: json['id'] as int,
    artisanId: json['artisan_id'] as String,
    name: json['nom'] as String,
    description: json['description'] as String?,
    city: json['ville'] as String,
    logoUrl: json['logo_url'] as String?,
    imageUrl: json['image_url'] as String?,
    status: BoutiqueStatus.fromDatabase(json['statut'] as String),
    createdAt: DateTime.parse(json['created_at'] as String),
    updatedAt: DateTime.parse(json['updated_at'] as String),
  );

  final int id;
  final String artisanId;
  final String name;
  final String? description;
  final String city;
  final String? logoUrl;
  final String? imageUrl;
  final BoutiqueStatus status;
  final DateTime createdAt;
  final DateTime updatedAt;
}
