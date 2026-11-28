import 'package:supabase_flutter/supabase_flutter.dart';

import '../../domain/model/auth_failure.dart';
import '../../domain/model/profile.dart';
import 'profile_service.dart';

class AuthService {
  AuthService(
    SupabaseClient supabase, {
    ProfileService? profiles,
    this._passwordResetRedirect,
  }) : _supabase = supabase,
       _profiles = profiles ?? ProfileService(supabase);

  final SupabaseClient _supabase;
  final ProfileService _profiles;
  final Uri? _passwordResetRedirect;
  bool _requestInProgress = false;

  Future<AuthResponse> signUp({
    required String name,
    required String email,
    required String password,
  }) => _run(() {
    final trimmedName = name.trim();
    if (trimmedName.isEmpty) throw AuthFailure.missingName;
    _validatePassword(password);
    return _supabase.auth.signUp(
      email: _validateEmail(email),
      password: password,
      data: {'nom': trimmedName},
    );
  });

  Future<AuthResponse> signIn({
    required String email,
    required String password,
  }) => _run(() {
    _validatePassword(password);
    return _supabase.auth.signInWithPassword(
      email: _validateEmail(email),
      password: password,
    );
  });

  Future<void> signOut() => _run(() => _supabase.auth.signOut());

  Future<AuthResponse> refreshSession() => _run(() {
    if (currentUser == null) throw AuthFailure.sessionRequired;
    return _supabase.auth.refreshSession();
  });

  Future<void> requestPasswordReauthentication() => _run(() {
    if (currentUser == null) throw AuthFailure.sessionRequired;
    return _supabase.auth.reauthenticate();
  });

  Future<void> updatePassword({required String password, String? nonce}) =>
      _run(() async {
        if (currentUser == null) throw AuthFailure.sessionRequired;
        _validatePassword(password);
        await _supabase.auth.updateUser(
          UserAttributes(password: password, nonce: nonce),
        );
      });

  bool get canRequestPasswordReset =>
      _passwordResetRedirect?.hasScheme ?? false;

  Future<void> requestPasswordReset({required String email}) => _run(() {
    if (!canRequestPasswordReset) throw AuthFailure.resetUnavailable;
    return _supabase.auth.resetPasswordForEmail(
      _validateEmail(email),
      redirectTo: _passwordResetRedirect.toString(),
    );
  });

  User? get currentUser => _supabase.auth.currentUser;

  Stream<AuthState> get authStateChanges => _supabase.auth.onAuthStateChange;

  Future<Profile?> getCurrentProfile() => _profiles.getCurrentProfile();

  Future<UserRole?> getCurrentRole() async => (await getCurrentProfile())?.role;

  // Retain the string API used by the original temporary form.
  Future<String?> getUserRole() async => (await getCurrentRole())?.name;

  Future<T> _run<T>(Future<T> Function() request) async {
    if (_requestInProgress) throw AuthFailure.requestInProgress;
    _requestInProgress = true;
    try {
      return await request();
    } on AuthFailure {
      rethrow;
    } on AuthException catch (error) {
      throw switch (error.code) {
        'invalid_credentials' => AuthFailure.invalidCredentials,
        'email_not_confirmed' => AuthFailure.emailNotConfirmed,
        'weak_password' => AuthFailure.weakPassword,
        'session_missing' ||
        'session_not_found' ||
        'session_expired' ||
        'refresh_token_not_found' ||
        'refresh_token_already_used' => AuthFailure.sessionRequired,
        'reauthentication_needed' ||
        'reauthentication_not_valid' ||
        'reauth_nonce_missing' => AuthFailure.reauthenticationRequired,
        'over_request_rate_limit' ||
        'over_email_send_rate_limit' => AuthFailure.rateLimited,
        _ when error.statusCode == '429' => AuthFailure.rateLimited,
        _ => AuthFailure.unavailable,
      };
    } on Exception {
      throw AuthFailure.unavailable;
    } finally {
      _requestInProgress = false;
    }
  }

  String _validateEmail(String email) {
    final trimmedEmail = email.trim();
    if (trimmedEmail.isEmpty) throw AuthFailure.missingEmail;
    return trimmedEmail;
  }

  void _validatePassword(String password) {
    if (password.isEmpty) throw AuthFailure.missingPassword;
  }
}
