import 'dart:async';

import '../../domain/model/profile.dart';
import 'auth_cubit.dart';

enum ProtectedDestination {
  addToCart,
  cart,
  checkout,
  addresses,
  orders,
  notifications,
  profileEdit,
  review,
  boutiqueOnboarding,
  artisan,
  admin,
}

enum NavigationAccess {
  waitForSession,
  authenticationRequired,
  waitForProfile,
  profileUnavailable,
  recoveryRequired,
  allowed,
  conversionRequired,
  forbidden,
  unsupported,
}

/// A local destination, never a raw URL, credential or executable callback.
typedef MarketplaceIntent = ({ProtectedDestination destination, int? recordId});
typedef NavigationDecision = ({
  NavigationAccess access,
  MarketplaceIntent intent,
});

class MarketplaceNavigation {
  MarketplaceNavigation(this._auth, {DateTime Function()? now})
    : _now = now ?? DateTime.now,
      _accountId = _auth.state.user?.id {
    _subscription = _auth.stream.listen(_trackAccount);
  }

  final AuthCubit _auth;
  final DateTime Function() _now;
  late final StreamSubscription<AuthViewState> _subscription;
  String? _accountId;
  MarketplaceIntent? _pending;
  DateTime? _expiresAt;
  bool _closed = false;

  NavigationDecision request(
    ProtectedDestination destination, {
    int? recordId,
  }) {
    cancel();
    final intent = (destination: destination, recordId: recordId);
    final state = _auth.state;
    _trackAccount(state);
    final access = _access(intent, state);
    if (access == NavigationAccess.authenticationRequired ||
        access == NavigationAccess.waitForSession ||
        access == NavigationAccess.waitForProfile) {
      _pending = intent;
      _expiresAt = _now().add(const Duration(minutes: 10));
    }
    return (access: access, intent: intent);
  }

  /// Call on auth state changes. A successful result is consumed once.
  /// It only authorizes navigation. Actions require a fresh user interaction.
  NavigationDecision? resume() {
    if (_closed) return null;
    final state = _auth.state;
    _trackAccount(state);
    final intent = _pending;
    if (intent == null) return null;
    if (!_now().isBefore(_expiresAt!)) {
      cancel();
      return null;
    }
    final access = _access(intent, state);
    if (access == NavigationAccess.authenticationRequired ||
        access == NavigationAccess.waitForSession ||
        access == NavigationAccess.waitForProfile) {
      return null;
    }
    if (access != NavigationAccess.profileUnavailable &&
        access != NavigationAccess.recoveryRequired) {
      cancel();
    }
    return (access: access, intent: intent);
  }

  void _trackAccount(AuthViewState state) {
    final current = state.user?.id;
    if (_accountId != null && _accountId != current) cancel();
    _accountId = current;
  }

  NavigationAccess _access(MarketplaceIntent intent, AuthViewState state) {
    if (_closed) return NavigationAccess.unsupported;
    if ((intent.recordId ?? 1) <= 0) return NavigationAccess.unsupported;
    if (state.isRestoringSession) return NavigationAccess.waitForSession;
    if (!state.isAuthenticated) return NavigationAccess.authenticationRequired;
    if (state.requiresPasswordUpdate) return NavigationAccess.recoveryRequired;
    if (state.phase == SessionPhase.profileLoading || state.isSubmitting) {
      return NavigationAccess.waitForProfile;
    }
    final role = state.profile?.role;
    if (state.profileStatus != ProfileStatus.ready || role == null) {
      return NavigationAccess.profileUnavailable;
    }
    return switch (intent.destination) {
      ProtectedDestination.profileEdit => NavigationAccess.unsupported,
      ProtectedDestination.notifications => NavigationAccess.allowed,
      ProtectedDestination.boutiqueOnboarding when role == UserRole.client =>
        NavigationAccess.conversionRequired,
      ProtectedDestination.boutiqueOnboarding || ProtectedDestination.artisan =>
        role == UserRole.artisan
            ? NavigationAccess.allowed
            : NavigationAccess.forbidden,
      ProtectedDestination.admin =>
        role == UserRole.admin
            ? NavigationAccess.allowed
            : NavigationAccess.forbidden,
      _ =>
        role == UserRole.client
            ? NavigationAccess.allowed
            : NavigationAccess.forbidden,
    };
  }

  void cancel() {
    _pending = null;
    _expiresAt = null;
  }

  Future<void> close() async {
    _closed = true;
    cancel();
    await _subscription.cancel();
  }
}
