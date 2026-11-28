class MarketplaceNotification {
  MarketplaceNotification.fromJson(Map<String, dynamic> json)
    : id = json['id'] as int,
      userId = json['utilisateur_id'] as String,
      title = json['titre'] as String,
      message = json['message'] as String,
      type = json['type'] as String,
      referenceId = json['reference_id'] as int?,
      isRead = json['est_lue'] as bool,
      createdAt = DateTime.parse(json['created_at'] as String);

  final int id;
  final String userId;
  final String title;
  final String message;
  final String type;
  final int? referenceId;
  final bool isRead;
  final DateTime createdAt;
}
