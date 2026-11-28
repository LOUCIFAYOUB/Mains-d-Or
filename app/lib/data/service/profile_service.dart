import 'package:supabase_flutter/supabase_flutter.dart';

import '../../domain/model/profile.dart';

class ProfileService {
  ProfileService(this._supabase);

  final SupabaseClient _supabase;

  Future<Profile?> getCurrentProfile() async {
    final userId = _supabase.auth.currentUser?.id;
    if (userId == null) return null;

    final row = await _supabase
        .from('profile')
        .select('id, nom, role, created_at')
        .eq('id', userId)
        .maybeSingle();

    if (row == null || _supabase.auth.currentUser?.id != userId) {
      return null;
    }
    if (row['id'] != userId) {
      throw const FormatException(
        'Profile identity did not match the session.',
      );
    }
    return Profile.fromJson(row);
  }
}
