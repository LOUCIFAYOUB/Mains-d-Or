import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/model/marketplace_failure.dart';
import '../auth/auth_cubit.dart';

enum MarketplaceStatus { initial, loading, ready, error }

class MarketplaceState<T> {
  const MarketplaceState({
    this.status = MarketplaceStatus.initial,
    this.data,
    this.failure,
    this.isSubmitting = false,
    this.mutationCompleted = false,
  });

  final MarketplaceStatus status;
  final T? data;
  final MarketplaceFailure? failure;
  final bool isSubmitting;

  /// The mutation succeeded even when its subsequent refresh failed.
  final bool mutationCompleted;
}

/// Scope one instance to the current authenticated account and screen.
class MarketplaceCubit<T> extends Cubit<MarketplaceState<T>> {
  MarketplaceCubit(
    this._reader, {
    AuthCubit? auth,
    bool resetOnRoleChange = true,
    this._allowGuestReads = false,
  }) : _auth = auth,
       _accountId = auth?.state.user?.id,
       super(MarketplaceState<T>()) {
    var role = auth?.state.profile?.role;
    _subscription = auth?.stream.listen((state) {
      final accountId = state.user?.id;
      if (_closing) return;
      final nextRole = state.profile?.role;
      final changed = role != null && role != nextRole;
      role = nextRole;
      if (accountId == _accountId && !(resetOnRoleChange && changed)) return;
      onScopeReset();
      _accountId = accountId;
      _generation++;
      emit(MarketplaceState<T>());
    });
  }

  final Future<T> Function() _reader;
  final AuthCubit? _auth;
  final bool _allowGuestReads;
  late final StreamSubscription<AuthViewState>? _subscription;
  String? _accountId;
  int _generation = 0;
  bool _closing = false;

  void onScopeReset() {}

  bool get _scopeIsCurrent =>
      !_closing && (_auth == null || _auth.state.user?.id == _accountId);

  bool _accepts(int generation) => _scopeIsCurrent && generation == _generation;

  T? _retainedData(MarketplaceFailure failure) =>
      failure == MarketplaceFailure.unauthenticated ||
          failure == MarketplaceFailure.forbidden
      ? null
      : state.data;

  bool _canStart({required bool mutation}) {
    if (!_scopeIsCurrent || state.isSubmitting) return false;
    if (_auth != null &&
        _accountId == null &&
        (mutation || !_allowGuestReads)) {
      emit(
        const MarketplaceState(
          status: MarketplaceStatus.error,
          failure: MarketplaceFailure.unauthenticated,
        ),
      );
      return false;
    }
    return true;
  }

  Future<void> refresh() async {
    if (!_canStart(mutation: false)) return;
    await _read();
  }

  Future<T> read() => _reader();

  Future<void> _read({bool committed = false}) async {
    final generation = ++_generation;
    emit(
      MarketplaceState(
        status: MarketplaceStatus.loading,
        data: state.data,
        isSubmitting: committed,
      ),
    );
    try {
      final data = await read();
      if (!_accepts(generation)) return;
      emit(
        MarketplaceState(
          status: MarketplaceStatus.ready,
          data: data,
          mutationCompleted: committed,
        ),
      );
    } on MarketplaceFailure catch (failure) {
      if (!_accepts(generation)) return;
      emit(
        MarketplaceState(
          status: MarketplaceStatus.error,
          data: _retainedData(failure),
          failure: failure,
          mutationCompleted: committed,
        ),
      );
    }
  }

  Future<void> submit(
    Future<void> Function() action, {
    bool reload = true,
  }) async {
    if (!_canStart(mutation: true)) return;
    final generation = ++_generation;
    emit(
      MarketplaceState(
        status: state.status,
        data: state.data,
        isSubmitting: true,
      ),
    );
    try {
      await action();
    } on MarketplaceFailure catch (failure) {
      if (_accepts(generation)) {
        emit(
          MarketplaceState(
            status: MarketplaceStatus.error,
            data: _retainedData(failure),
            failure: failure,
          ),
        );
      }
      return;
    }
    if (!_accepts(generation)) return;
    if (reload) {
      await _read(committed: true);
    } else {
      emit(
        MarketplaceState(
          status: MarketplaceStatus.ready,
          data: state.data,
          mutationCompleted: true,
        ),
      );
    }
  }

  @override
  Future<void> close() async {
    _closing = true;
    await _subscription?.cancel();
    await super.close();
  }
}
