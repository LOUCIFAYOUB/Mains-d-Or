import 'package:flutter_test/flutter_test.dart';
import 'package:main_dor/presentation/auth/auth_cubit.dart';
import 'package:main_dor/presentation/auth/marketplace_navigation.dart';

import 'support/fake_auth_service.dart';

void main() {
  late FakeAuthService service;
  late AuthCubit auth;
  late MarketplaceNavigation navigation;
  late DateTime now;

  setUp(() {
    service = FakeAuthService();
    auth = AuthCubit(service);
    now = DateTime.utc(2026, 11, 28);
    navigation = MarketplaceNavigation(auth, now: () => now);
  });

  tearDown(() async {
    await navigation.close();
    await auth.close();
    await service.events.close();
  });

  test('startup and guest are separate from auth failure', () {
    expect(const AuthViewState().phase, SessionPhase.restoring);
    expect(auth.state.phase, SessionPhase.guest);
  });

  test(
    'guest login resumes a scoped destination once with no mutation',
    () async {
      final decision = navigation.request(
        ProtectedDestination.addToCart,
        recordId: 42,
      );
      expect(decision.access, NavigationAccess.authenticationRequired);
      expect(navigation.resume(), isNull);
      await auth.signIn(email: 'example@example.test', password: 'fixture');
      await Future<void>.delayed(Duration.zero);
      expect(auth.state.phase, SessionPhase.verified);
      final result = navigation.resume();
      expect(result?.access, NavigationAccess.allowed);
      expect(result?.intent.recordId, 42);
      expect(navigation.resume(), isNull);
    },
  );

  test('email confirmation leaves guest protected action pending', () async {
    navigation.request(ProtectedDestination.checkout);
    await auth.signUp(
      name: 'Example',
      email: 'example@example.test',
      password: 'fixture',
    );
    expect(auth.state.notice, AuthNotice.confirmEmail);
    expect(auth.state.phase, SessionPhase.guest);
    expect(navigation.resume(), isNull);
  });

  test('gate rejects admin route and identifies client onboarding without conversion', () async {
    expect(
      navigation.request(ProtectedDestination.boutiqueOnboarding).access,
      NavigationAccess.authenticationRequired,
    );
    await auth.signIn(email: 'example@example.test', password: 'fixture');
    await Future<void>.delayed(Duration.zero);
    expect(navigation.resume()?.access, NavigationAccess.conversionRequired);
    expect(
      navigation.request(ProtectedDestination.admin).access,
      NavigationAccess.forbidden,
    );
    expect(
      navigation.request(ProtectedDestination.profileEdit).access,
      NavigationAccess.unsupported,
    );
  });

  test('expired intent cannot reopen a destination after login', () async {
    navigation.request(ProtectedDestination.cart);
    now = now.add(const Duration(minutes: 11));
    await auth.signIn(email: 'example@example.test', password: 'fixture');
    await Future<void>.delayed(Duration.zero);
    expect(navigation.resume(), isNull);
  });
}
