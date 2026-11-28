import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:main_dor/data/service/auth_service.dart';
import 'package:main_dor/domain/model/auth_failure.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'support/fake_auth_service.dart';

class _FakeClient extends Fake implements SupabaseClient {
  @override
  final _FakeGoTrueClient auth = _FakeGoTrueClient();
}

class _FakeGoTrueClient extends Fake implements GoTrueClient {
  Map<String, dynamic>? metadata;
  String? receivedEmail;
  String? receivedRedirect;
  Completer<AuthResponse>? pendingLogin;
  UserAttributes? updatedAttributes;
  AuthException? refreshError;

  @override
  User? currentUser;

  @override
  Future<AuthResponse> refreshSession([String? refreshToken]) async {
    if (refreshError case final error?) throw error;
    return AuthResponse(user: currentUser);
  }

  @override
  Future<UserResponse> updateUser(
    UserAttributes attributes, {
    String? emailRedirectTo,
  }) async {
    updatedAttributes = attributes;
    return UserResponse.fromJson(FakeAuthService.user.toJson());
  }

  @override
  Future<AuthResponse> signUp({
    String? email,
    String? phone,
    required String password,
    String? emailRedirectTo,
    Map<String, dynamic>? data,
    String? captchaToken,
    OtpChannel channel = OtpChannel.sms,
  }) async {
    receivedEmail = email;
    metadata = data;
    return AuthResponse();
  }

  @override
  Future<AuthResponse> signInWithPassword({
    String? email,
    String? phone,
    required String password,
    String? captchaToken,
  }) async => pendingLogin!.future;

  @override
  Future<void> resetPasswordForEmail(
    String email, {
    String? redirectTo,
    String? captchaToken,
  }) async {
    receivedEmail = email;
    receivedRedirect = redirectTo;
  }
}

void main() {
  late _FakeClient client;
  late AuthService service;

  setUp(() {
    client = _FakeClient();
    service = AuthService(client);
  });

  test(
    'password update requires a session and sends only password and nonce',
    () async {
      await expectLater(
        service.updatePassword(password: 'fixture-password'),
        throwsA(AuthFailure.sessionRequired),
      );
      expect(client.auth.updatedAttributes, isNull);
      client.auth.currentUser = FakeAuthService.user;
      await service.updatePassword(
        password: 'fixture-password',
        nonce: 'fixture-nonce',
      );
      expect(client.auth.updatedAttributes?.toJson(), {
        'password': 'fixture-password',
        'nonce': 'fixture-nonce',
      });
    },
  );

  test('expired refresh maps to a safe session failure', () async {
    client.auth.currentUser = FakeAuthService.user;
    client.auth.refreshError = const AuthException(
      'raw SDK message',
      code: 'session_missing',
    );
    await expectLater(
      service.refreshSession(),
      throwsA(AuthFailure.sessionRequired),
    );
  });

  test('registration passes nom and leaves the role to the trigger', () async {
    await service.signUp(
      name: '  Example User  ',
      email: '  example@example.test ',
      password: 'test password',
    );
    expect(client.auth.receivedEmail, 'example@example.test');
    expect(client.auth.metadata, {'nom': 'Example User'});
  });

  test('reset requires a configured redirect', () async {
    await expectLater(
      service.requestPasswordReset(email: 'example@example.test'),
      throwsA(AuthFailure.resetUnavailable),
    );
    expect(client.auth.receivedEmail, isNull);

    final configured = AuthService(
      client,
      passwordResetRedirect: Uri.parse('https://example.test/recovery'),
    );
    await configured.requestPasswordReset(email: ' example@example.test ');
    expect(client.auth.receivedEmail, 'example@example.test');
    expect(client.auth.receivedRedirect, 'https://example.test/recovery');
  });

  test(
    'rejects overlaps, maps server errors, and unlocks after failure',
    () async {
      final pending = client.auth.pendingLogin = Completer<AuthResponse>();
      final first = service.signIn(
        email: 'example@example.test',
        password: 'test password',
      );
      final failure = expectLater(
        first,
        throwsA(AuthFailure.emailNotConfirmed),
      );

      await expectLater(
        service.signOut(),
        throwsA(AuthFailure.requestInProgress),
      );
      pending.completeError(
        const AuthException('Raw diagnostic', code: 'email_not_confirmed'),
      );
      await failure;
      await service.signUp(
        name: 'Example User',
        email: 'example@example.test',
        password: 'test password',
      );
    },
  );
}
