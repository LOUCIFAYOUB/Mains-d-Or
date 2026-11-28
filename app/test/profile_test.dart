import 'package:flutter_test/flutter_test.dart';
import 'package:main_dor/domain/model/profile.dart';

void main() {
  test('maps documented profile fields and timestamp', () {
    final profile = Profile.fromJson({
      'id': 'aaf24dd6-b7aa-41ff-b143-57c0f3c8d7be',
      'nom': 'Example user',
      'role': 'artisan',
      'created_at': '2026-11-25T10:00:00+01:00',
    });

    expect(profile.id, 'aaf24dd6-b7aa-41ff-b143-57c0f3c8d7be');
    expect(profile.name, 'Example user');
    expect(profile.role, UserRole.artisan);
    expect(profile.createdAt, DateTime.utc(2026, 11, 25, 9));
  });

  test('recognizes only the three documented role values', () {
    for (final role in UserRole.values) {
      expect(UserRole.fromDatabase(role.name), role);
    }
    for (final unknown in [null, 'owner', "'client'", 1]) {
      expect(UserRole.fromDatabase(unknown), isNull);
    }
  });
}
