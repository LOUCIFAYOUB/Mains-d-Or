import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../data/service/auth_service.dart';
import '../../domain/model/auth_failure.dart';
import '../../domain/model/profile.dart';

enum ProfileStatus { idle, loading, ready, missing, unknownRole, failed }

enum AuthNotice { confirmEmail, resetEmailRequested, passwordUpdated }

enum SessionPhase {
  restoring,
  guest,
  authenticating,
  profileLoading,
  verified,
  authFailed,
  profileUnavailable,
}

class AuthViewState {
  const AuthViewState({
    this.user,
    this.profile,
    this.profileStatus = ProfileStatus.idle,
    this.isSubmitting = false,
    this.failure,
    this.notice,
    this.requiresPasswordUpdate = false,
    this.isRestoringSession = true,
  });

  final User? user;
  final Profile? profile;
  final ProfileStatus profileStatus;
  final bool isSubmitting;
  final AuthFailure? failure;
  final AuthNotice? notice;
  final bool requiresPasswordUpdate;
  final bool isRestoringSession;

  bool get isAuthenticated => user != null;

  SessionPhase get phase {
    if (isRestoringSession) return SessionPhase.restoring;
    if (isSubmitting) return SessionPhase.authenticating;
    if (failure != null && user == null) return SessionPhase.authFailed;
    if (user == null) return SessionPhase.guest;
    return switch (profileStatus) {
      ProfileStatus.idle ||
      ProfileStatus.loading => SessionPhase.profileLoading,
      ProfileStatus.ready => SessionPhase.verified,
      _ => SessionPhase.profileUnavailable,
    };
  }
}

class AuthCubit extends Cubit<AuthViewState> {
  AuthCubit(this._auth) : super(const AuthViewState()) {
    _subscription = _auth.authStateChanges.listen(
      (change) {
        if (change.event == AuthChangeEvent.passwordRecovery) {
          _recoveringUserId = change.session?.user.id;
        }
        _syncSession();
      },
      onError: (Object error) {
        _failure = AuthFailure.unavailable;
        _syncSession();
      },
    );
    // Supabase.initialize has already loaded the persisted session.
    _syncSession();
  }

  final AuthService _auth;
  late final StreamSubscription<AuthState> _subscription;

  User? _user;
  Profile? _profile;
  ProfileStatus _profileStatus = ProfileStatus.idle;
  bool _isSubmitting = false;
  AuthFailure? _failure;
  AuthNotice? _notice;
  int _profileRequest = 0;
  bool _closing = false;
  String? _recoveringUserId;

  bool get canRequestPasswordReset => _auth.canRequestPasswordReset;

  Future<void> signUp({
    required String name,
    required String email,
    required String password,
  }) => _submit(() async {
    final result = await _auth.signUp(
      name: name,
      email: email,
      password: password,
    );
    if (result.session == null) _notice = AuthNotice.confirmEmail;
  });

  Future<void> signIn({required String email, required String password}) =>
      _submit(() async {
        final result = await _auth.signIn(email: email, password: password);
        if (result.session == null) throw AuthFailure.unavailable;
      });

  Future<void> signOut() => _submit(_auth.signOut);

  Future<void> refreshSession() => _submit(() async {
    await _auth.refreshSession();
  });

  Future<void> requestPasswordReauthentication() =>
      _submit(_auth.requestPasswordReauthentication);

  Future<void> updatePassword({required String password, String? nonce}) =>
      _submit(() async {
        await _auth.updatePassword(password: password, nonce: nonce);
        _recoveringUserId = null;
        _notice = AuthNotice.passwordUpdated;
      });

  Future<void> requestPasswordReset({required String email}) =>
      _submit(() async {
        await _auth.requestPasswordReset(email: email);
        _notice = AuthNotice.resetEmailRequested;
      });

  Future<void> refreshProfile() async {
    final userId = _user?.id;
    if (_closing || userId == null || _profileStatus == ProfileStatus.loading) {
      return;
    }
    await _loadProfile(userId);
  }

  Future<void> _submit(Future<void> Function() action) async {
    if (_closing || _isSubmitting) return;
    _isSubmitting = true;
    _failure = null;
    _notice = null;
    _publish();
    try {
      await action();
    } on AuthFailure catch (failure) {
      _failure = failure;
    } finally {
      _isSubmitting = false;
      _syncSession();
    }
  }

  void _syncSession() {
    if (_closing) return;
    final current = _auth.currentUser;
    if (_recoveringUserId != current?.id) _recoveringUserId = null;
    final changedUser = current?.id != _user?.id;
    _user = current;
    if (!changedUser) {
      _publish();
      return;
    }

    _profile = null;
    _failure = null;
    _notice = null;
    if (current == null) {
      _profileRequest++;
      _profileStatus = ProfileStatus.idle;
      _publish();
    } else {
      unawaited(_loadProfile(current.id));
    }
  }

  Future<void> _loadProfile(String userId) async {
    final request = ++_profileRequest;
    _profile = null;
    _profileStatus = ProfileStatus.loading;
    _publish();
    Profile? profile;
    var status = ProfileStatus.failed;
    try {
      profile = await _auth.getCurrentProfile();
      status = switch (profile) {
        null => ProfileStatus.missing,
        Profile(role: null) => ProfileStatus.unknownRole,
        _ => ProfileStatus.ready,
      };
    } on Exception {
      // Keep the session active when the database query fails.
    } on TypeError {
      // A response that violates the schema also leaves the session active.
    }
    if (_closing ||
        request != _profileRequest ||
        _auth.currentUser?.id != userId) {
      return;
    }
    _profile = profile;
    _profileStatus = status;
    _publish();
  }

  void _publish() {
    if (_closing) return;
    emit(
      AuthViewState(
        user: _user,
        profile: _profile,
        profileStatus: _profileStatus,
        isSubmitting: _isSubmitting,
        failure: _failure,
        notice: _notice,
        requiresPasswordUpdate: _recoveringUserId != null,
        isRestoringSession: false,
      ),
    );
  }

  @override
  Future<void> close() async {
    _closing = true;
    await _subscription.cancel();
    await super.close();
  }
}
