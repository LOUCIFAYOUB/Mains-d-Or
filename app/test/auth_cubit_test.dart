import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:main_dor/domain/model/auth_failure.dart';
import 'package:main_dor/presentation/auth/auth_cubit.dart';

import 'support/fake_auth_service.dart';

void main() {
  test(
    'a recovery session requests a password update until it succeeds',
    () async {
      final service = FakeAuthService();
      final cubit = AuthCubit(service);
      addTearDown(() async {
        await cubit.close();
        await service.events.close();
      });
      service.currentUser = FakeAuthService.user;
      service.events.add(
        AuthState(AuthChangeEvent.passwordRecovery, FakeAuthService.session),
      );
      expect(cubit.state.requiresPasswordUpdate, isTrue);
      await cubit.updatePassword(password: 'fixture-password');
      expect(cubit.state.requiresPasswordUpdate, isFalse);
      expect(cubit.state.notice, AuthNotice.passwordUpdated);
    },
  );
  late FakeAuthService service;

  setUp(() => service = FakeAuthService());
  tearDown(() => service.events.close());

  test('loads a restored session and its profile', () async {
    service.currentUser = FakeAuthService.user;
    final cubit = AuthCubit(service);
    addTearDown(cubit.close);

    expect(cubit.state.isAuthenticated, isTrue);
    expect(cubit.state.profileStatus, ProfileStatus.loading);
    await cubit.stream.firstWhere(
      (state) => state.profileStatus == ProfileStatus.ready,
    );
    expect(cubit.state.profile, FakeAuthService.profile);
  });

  test('ignores overlapping requests and clears profile on logout', () async {
    final cubit = AuthCubit(service);
    addTearDown(cubit.close);
    service.signInGate = Completer<void>();

    final login = cubit.signIn(email: 'example@example.test', password: 'test');
    expect(cubit.state.isSubmitting, isTrue);
    await cubit.signIn(email: 'example@example.test', password: 'test');
    expect(service.signInCalls, 1);
    service.signInGate!.complete();
    await login;
    expect(cubit.state.isAuthenticated, isTrue);

    await cubit.signOut();
    expect(cubit.state.isAuthenticated, isFalse);
    expect(cubit.state.profile, isNull);
    expect(cubit.state.profileStatus, ProfileStatus.idle);
  });

  test('ignores an old profile response after sign-out', () async {
    final pendingProfile = Completer();
    service.loadProfile = () async {
      await pendingProfile.future;
      return FakeAuthService.profile;
    };
    service.currentUser = FakeAuthService.user;
    final cubit = AuthCubit(service);
    addTearDown(cubit.close);

    await service.signOut();
    pendingProfile.complete();
    await Future<void>.delayed(Duration.zero);
    expect(cubit.state.isAuthenticated, isFalse);
    expect(cubit.state.profile, isNull);
  });

  test('keeps a session after profile failure and supports retry', () async {
    service.loadProfile = () async => throw const FormatException();
    final cubit = AuthCubit(service);
    addTearDown(cubit.close);

    final profileFailed = cubit.stream.firstWhere(
      (state) => state.profileStatus == ProfileStatus.failed,
    );
    await cubit.signIn(email: 'example@example.test', password: 'test');
    await profileFailed;
    expect(cubit.state.isAuthenticated, isTrue);
    expect(cubit.state.failure, isNull);
    expect(cubit.state.profileStatus, ProfileStatus.failed);

    service.loadProfile = () async => FakeAuthService.profile;
    await cubit.refreshProfile();
    expect(cubit.state.profileStatus, ProfileStatus.ready);
  });

  test('signup without a session prompts email confirmation', () async {
    final cubit = AuthCubit(service);
    addTearDown(cubit.close);

    await cubit.signUp(
      name: 'Example',
      email: 'example@example.test',
      password: 'test',
    );
    expect(cubit.state.notice, AuthNotice.confirmEmail);
    expect(cubit.state.isAuthenticated, isFalse);
  });

  test(
    'exposes safe authentication failures without leaving loading active',
    () async {
      service.signInFailure = AuthFailure.invalidCredentials;
      final cubit = AuthCubit(service);
      addTearDown(cubit.close);

      await cubit.signIn(email: 'example@example.test', password: 'test');
      expect(cubit.state.failure, AuthFailure.invalidCredentials);
      expect(cubit.state.isSubmitting, isFalse);
      expect(cubit.state.isAuthenticated, isFalse);
    },
  );
}
