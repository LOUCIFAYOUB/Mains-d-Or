class Review {
  Review.fromJson(Map<String, dynamic> json)
    : id = json['id'] as int,
      clientId = json['client_id'] as String,
      productId = json['produit_id'] as int,
      rating = json['note'] as int,
      comment = json['commentaire'] as String?,
      createdAt = DateTime.parse(json['created_at'] as String),
      updatedAt = DateTime.parse(json['updated_at'] as String);

  final int id;
  final String clientId;
  final int productId;
  final int rating;
  final String? comment;
  final DateTime createdAt;
  final DateTime updatedAt;
}
