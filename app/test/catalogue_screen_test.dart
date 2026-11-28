import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:main_dor/data/service/boutique_service.dart';
import 'package:main_dor/data/service/category_service.dart';
import 'package:main_dor/data/service/product_service.dart';
import 'package:main_dor/presentation/auth/auth_test_app.dart';
import 'package:main_dor/presentation/auth/auth_cubit.dart';
import 'package:main_dor/presentation/catalogue/catalogue_test_screen.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'support/catalogue_rows.dart';
import 'support/fake_auth_service.dart';

void main() {
  late SupabaseClient client;
  late List<Map<String, dynamic>> products;
  late List<Uri> productRequests;

  setUp(() {
    products = [productRow(11)];
    productRequests = [];
    client = SupabaseClient(
      'https://catalogue.example.test',
      'local-test-key',
      authOptions: const AuthClientOptions(autoRefreshToken: false),
      httpClient: MockClient((request) async {
        final table = request.url.pathSegments.last;
        final idFilter = request.url.queryParameters['id'];
        if (table == 'produit') productRequests.add(request.url);
        final rows = switch (table) {
          'categorie' => [categoryRow(3)],
          'produit' when request.url.queryParameters['id'] == 'eq.11' => [
            {...productRow(11), 'boutique': boutiqueRow(8)},
          ],
          'produit' when idFilter == 'gt.14' => products.skip(2).toList(),
          'produit' => products,
          _ => <Map<String, dynamic>>[],
        };
        return http.Response(
          jsonEncode(rows),
          200,
          headers: {'content-type': 'application/json'},
          request: request,
        );
      }),
    );
  });
  tearDown(() => client.dispose());

  testWidgets('loads two products first and appends the last product once', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(800, 850));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    products = [
      {...productRow(11), 'nom': 'Clay bowl'},
      {...productRow(14), 'nom': 'Ceramic vase'},
      {...productRow(21), 'nom': 'Stone plate'},
    ];
    await tester.pumpWidget(
      MaterialApp(
        home: CatalogueTestScreen(
          products: ProductService(client),
          boutiques: BoutiqueService(client),
          categories: CategoryService(client),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Clay bowl'), findsOneWidget);
    expect(find.text('Ceramic vase'), findsOneWidget);
    expect(find.text('Stone plate'), findsNothing);
    final loadMore = find.text('Load more');
    expect(loadMore, findsOneWidget);
    // The request includes one lookahead row to detect another page.
    expect(productRequests.single.queryParameters['limit'], '3');

    await tester.tap(loadMore);
    await tester.pumpAndSettle();

    expect(productRequests, hasLength(2));
    expect(productRequests.last.queryParameters['id'], 'gt.14');
    expect(find.text('Clay bowl'), findsOneWidget);
    expect(find.text('Ceramic vase'), findsOneWidget);
    expect(find.text('Stone plate'), findsOneWidget);
    expect(loadMore, findsNothing);
  });

  testWidgets('signed-out visitor can open the catalogue and product details', (
    tester,
  ) async {
    final auth = FakeAuthService();
    final cubit = AuthCubit(auth);
    addTearDown(() async {
      await cubit.close();
      await auth.events.close();
    });

    await tester.pumpWidget(
      BlocProvider.value(
        value: cubit,
        child: AuthTestApp(
          catalogueBuilder: (_) => CatalogueTestScreen(
            products: ProductService(client),
            boutiques: BoutiqueService(client),
            categories: CategoryService(client),
          ),
        ),
      ),
    );

    expect(cubit.state.isAuthenticated, isFalse);
    await tester.tap(find.text('Test Catalogue'));
    await tester.pumpAndSettle();
    expect(find.text('Product name'), findsOneWidget);

    final product = find.text('Clay bowl');
    await tester.ensureVisible(product);
    await tester.tap(product);
    await tester.pumpAndSettle();
    expect(find.text('Product details'), findsOneWidget);
    expect(find.text('Stock: 4'), findsOneWidget);
    expect(find.text('Clay studio'), findsOneWidget);
    expect(cubit.state.isAuthenticated, isFalse);
  });
}
