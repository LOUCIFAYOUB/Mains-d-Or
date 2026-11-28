enum UserRole {
  client,
  artisan,
  admin;

  static UserRole? fromDatabase(Object? value) => switch (value) {
    'client' => client,
    'artisan' => artisan,
    'admin' => admin,
    _ => null,
  };
}

class Profile {
  const Profile({
    required this.id,
    required this.name,
    required this.createdAt,
    required this.role,
  });

  factory Profile.fromJson(Map<String, dynamic> json) => Profile(
    id: json['id'] as String,
    name: json['nom'] as String,
    createdAt: DateTime.parse(json['created_at'] as String),
    role: UserRole.fromDatabase(json['role']),
  );

  final String id;
  final String name;
  final DateTime createdAt;

  /// Null for absent or unrecognized roles. Never grants privileged access.
  final UserRole? role;
}
