import 'package:supabase_flutter/supabase_flutter.dart';

class AuthService {
  final SupabaseClient _supabase = Supabase.instance.client;

  // Récupérer l'utilisateur actuel (pour maintenir la session - F4)
  User? get currentUser => _supabase.auth.currentUser;

  // Écouter les changements d'état de connexion
  Stream<AuthState> get authStateChanges => _supabase.auth.onAuthStateChange;

  // Connexion (F2)
  Future<AuthResponse> signIn({
    required String email,
    required String password,
  }) async {
    return await _supabase.auth.signInWithPassword(
      email: email,
      password: password,
    );
  }

  // Inscription avec nom et rôle (F1)
  Future<AuthResponse> signUp({
    required String email,
    required String password,
    required String fullName,
    required String role, // 'buyer' ou 'artisan'
  }) async {
    final response = await _supabase.auth.signUp(
      email: email,
      password: password,
      data: {
        'full_name': fullName,
        'role': role,
      },
    );
    return response;
  }

  // Déconnexion (F2)
  Future<void> signOut() async {
    await _supabase.auth.signOut();
  }
}