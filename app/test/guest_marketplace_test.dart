import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:main_dor/data/service/boutique_service.dart';
import 'package:main_dor/data/service/category_service.dart';
import 'package:main_dor/data/service/product_service.dart';
import 'package:main_dor/data/service/review_service.dart';
import 'package:main_dor/presentation/auth/auth_cubit.dart';
import 'package:main_dor/presentation/catalogue/catalogue_test_screen.dart';
import 'package:main_dor/presentation/catalogue/guest_marketplace_app.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'support/catalogue_rows.dart';
import 'support/fake_auth_service.dart';

void main() {
  late SupabaseClient publicClient;
  late List<http.Request> requests;

  setUp(() {
    requests = [];
    publicClient = SupabaseClient(
      'https://catalogue.example.test',
      'sb_publishable_fixture',
      accessToken: () async => null,
      authOptions: const AuthClientOptions(autoRefreshToken: false),
      httpClient: MockClient((request) async {
        requests.add(request);
        final rows = switch (request.url.pathSegments.last) {
          'categorie' => [categoryRow(3)],
          'boutique' => [boutiqueRow(8)],
          'produit' when request.url.queryParameters['id'] == 'eq.11' => [
            {...productRow(11), 'boutique': boutiqueRow(8)},
          ],
          'produit' => [productRow(11)],
          _ => [],
        };
        return http.Response(
          jsonEncode(rows),
          200,
          request: request,
          headers: {'content-type': 'application/json'},
        );
      }),
    );
  });
  tearDown(() => publicClient.dispose());

  testWidgets('first launch shows public products, details and reviews', (
    tester,
  ) async {
    final service = FakeAuthService();
    final auth = AuthCubit(service);
    addTearDown(() async {
      await auth.close();
      await service.events.close();
    });
    await tester.pumpWidget(
      BlocProvider.value(
        value: auth,
        child: GuestMarketplaceApp(
          products: ProductService(publicClient),
          boutiques: BoutiqueService(publicClient),
          categories: CategoryService(publicClient),
          reviews: ReviewService(publicClient),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Test Catalogue'), findsOneWidget);
    expect(find.text('Test Login'), findsNothing);
    expect(auth.state.phase, SessionPhase.guest);
    final product = find.text('Clay bowl');
    await tester.ensureVisible(product);
    await tester.tap(product);
    await tester.pumpAndSettle();
    expect(find.text('Product details'), findsOneWidget);
    await tester.ensureVisible(find.text('No reviews yet.'));
    expect(find.text('Reviews'), findsOneWidget);
    expect(requests.any((r) => r.url.path.endsWith('/avis')), isTrue);
    expect(requests.every((r) => r.method == 'GET'), isTrue);
    for (final request in requests) {
      expect(request.headers['apikey'], 'sb_publishable_fixture');
      // The pinned SDK may repeat the publishable key as a gateway bearer.
      expect(
        request.headers['authorization'],
        anyOf(isNull, 'Bearer sb_publishable_fixture'),
      );
    }
  });

  testWidgets('restored account can log out back to public catalogue', (
    tester,
  ) async {
    final service = FakeAuthService()..currentUser = FakeAuthService.user;
    final auth = AuthCubit(service);
    addTearDown(() async {
      await auth.close();
      await service.events.close();
    });
    await tester.pumpWidget(
      BlocProvider.value(
        value: auth,
        child: GuestMarketplaceApp(
          products: ProductService(publicClient),
          boutiques: BoutiqueService(publicClient),
          categories: CategoryService(publicClient),
          reviews: ReviewService(publicClient),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Account'), findsOneWidget);
    await tester.tap(find.text('Account'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Test Logout'));
    await tester.pumpAndSettle();
    expect(find.text('Test Catalogue'), findsOneWidget);
    expect(find.text('Sign in'), findsOneWidget);
    expect(auth.state.profile, isNull);
  });

  testWidgets(
    'private object references and failed image loads show placeholders',
    (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Row(
            children: [
              CatalogueImage(url: 'images-produits/fixture.png'),
              CatalogueImage(url: 'https://example.test/expired-image'),
            ],
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.image_outlined), findsOneWidget);
      expect(find.byIcon(Icons.broken_image_outlined), findsOneWidget);
    },
  );
}
