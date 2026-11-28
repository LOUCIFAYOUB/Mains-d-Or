import 'dart:async';

import 'package:main_dor/data/service/auth_service.dart';
import 'package:main_dor/domain/model/auth_failure.dart';
import 'package:main_dor/domain/model/profile.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class FakeAuthService implements AuthService {
  final events = StreamController<AuthState>.broadcast(sync: true);

  static const user = User(
    id: 'aaf24dd6-b7aa-41ff-b143-57c0f3c8d7be',
    appMetadata: {},
    userMetadata: {},
    aud: 'authenticated',
    createdAt: '2026-11-25T10:00:00Z',
  );

  static final session = Session(
    accessToken: 'test-only',
    tokenType: 'bearer',
    user: user,
  );

  static final profile = Profile(
    id: user.id,
    name: 'Example user',
    createdAt: DateTime.utc(2026, 11, 25),
    role: UserRole.client,
  );

  @override
  User? currentUser;
  Future<Profile?> Function() loadProfile = () async => profile;
  Completer<void>? signInGate;
  AuthFailure? signInFailure;
  int signInCalls = 0;

  @override
  Stream<AuthState> get authStateChanges => events.stream;

  @override
  bool get canRequestPasswordReset => false;

  @override
  Future<AuthResponse> signIn({
    required String email,
    required String password,
  }) async {
    signInCalls++;
    await signInGate?.future;
    final failure = signInFailure;
    if (failure != null) throw failure;
    currentUser = user;
    events.add(AuthState(AuthChangeEvent.signedIn, session));
    return AuthResponse(session: session);
  }

  @override
  Future<AuthResponse> signUp({
    required String name,
    required String email,
    required String password,
  }) async => AuthResponse(user: user);

  @override
  Future<void> signOut() async {
    currentUser = null;
    events.add(const AuthState(AuthChangeEvent.signedOut, null));
  }

  @override
  Future<void> requestPasswordReset({required String email}) async =>
      throw AuthFailure.resetUnavailable;

  @override
  Future<AuthResponse> refreshSession() async => AuthResponse(session: session);

  @override
  Future<void> requestPasswordReauthentication() async {}

  @override
  Future<void> updatePassword({
    required String password,
    String? nonce,
  }) async {}

  @override
  Future<Profile?> getCurrentProfile() => loadProfile();

  @override
  Future<UserRole?> getCurrentRole() async => (await getCurrentProfile())?.role;

  @override
  Future<String?> getUserRole() async => (await getCurrentRole())?.name;
}
