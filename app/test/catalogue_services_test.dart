import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:main_dor/data/service/boutique_service.dart';
import 'package:main_dor/data/service/category_service.dart';
import 'package:main_dor/data/service/product_service.dart';
import 'package:main_dor/domain/model/catalogue_query.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'support/catalogue_rows.dart';

void main() {
  late SupabaseClient client;
  late List<http.Request> requests;
  late http.Response Function() respond;

  setUp(() {
    requests = [];
    respond = () => _json([]);
    client = SupabaseClient(
      'https://catalogue.example.test',
      'local-test-key',
      httpClient: MockClient((request) async {
        requests.add(request);
        final response = respond();
        return http.Response(
          response.body,
          response.statusCode,
          headers: response.headers,
          request: request,
        );
      }),
    );
  });
  tearDown(() => client.dispose());

  test(
    'combines product filters, approval, active flag and cursor on server',
    () async {
      respond = () => _json([productRow(11), productRow(14), productRow(21)]);
      final service = ProductService(client);
      const query = ProductQuery(
        keyword: '  Bowl 100%_ ',
        categoryId: 3,
        minPrice: 2,
        maxPrice: 25.5,
        city: ' Fes ',
      );
      final page = await service.getProducts(
        query: query,
        afterId: 10,
        pageSize: 2,
      );

      final request = requests.single;
      final params = request.url.queryParametersAll;
      expect(request.method, 'GET');
      expect(request.url.path, '/rest/v1/produit');
      expect(params['select']!.single, contains('boutique!inner(id)'));
      expect(params['actif'], ['eq.true']);
      expect(params['boutique.statut'], ['eq.approuvee']);
      expect(params['nom'], [r'ilike.%Bowl 100\%\_%']);
      expect(params['categorie_id'], ['eq.3']);
      expect(params['prix'], ['gte.2', 'lte.25.5']);
      expect(params['boutique.ville'], ['ilike.Fes']);
      expect(params['id'], ['gt.10']);
      expect(params['order']!.single, startsWith('id.asc'));
      expect(params['limit'], ['3']);
      expect(page.items.map((product) => product.id), [11, 14]);
      expect(page.nextAfterId, 14);

      respond = () => _json([productRow(21)]);
      final last = await service.getProducts(
        query: query,
        afterId: page.nextAfterId,
        pageSize: 2,
      );
      expect(requests.last.url.queryParameters['id'], 'gt.14');
      expect(requests.last.url.queryParameters['boutique.ville'], 'ilike.Fes');
      expect(last.nextAfterId, isNull);
    },
  );

  for (final city in ['FES', 'fes', 'FeS']) {
    test('uses a whole-city ILIKE filter for $city', () async {
      await ProductService(client)
          .getProducts(query: ProductQuery(city: '  $city  '));
      expect(
        requests.single.url.queryParameters['boutique.ville'],
        'ilike.$city',
      );
    });
  }

  test('escapes LIKE wildcard characters and backslashes in cities', () async {
    await ProductService(client)
        .getProducts(query: const ProductQuery(city: r'  City%_\East  '));
    expect(
      requests.single.url.queryParameters['boutique.ville'],
      r'ilike.City\%\_\\East',
    );
  });

  test('omits the city filter for whitespace-only input', () async {
    await ProductService(client)
        .getProducts(query: const ProductQuery(city: '  '));
    expect(requests.single.url.queryParameters['boutique.ville'], isNull);
  });

  test(
    'checks invalid page size, prices and search before sending requests',
    () async {
      final products = ProductService(client);
      await expectLater(
        products.getProducts(pageSize: 0),
        throwsA(CatalogueFailure.invalidPageSize),
      );
      for (final query in const [
        ProductQuery(minPrice: -1),
        ProductQuery(minPrice: 20, maxPrice: 10),
        ProductQuery(maxPrice: double.infinity),
      ]) {
        await expectLater(
          products.getProducts(query: query),
          throwsA(CatalogueFailure.invalidPrice),
        );
      }
      await expectLater(
        BoutiqueService(client).getBoutiques(keyword: '*'),
        throwsA(CatalogueFailure.invalidSearch),
      );
      expect(requests, isEmpty);
    },
  );

  test('searches approved boutiques and reads categories', () async {
    respond = () => _json([boutiqueRow(8)]);
    final boutiques = BoutiqueService(client);
    final page = await boutiques.getBoutiques(keyword: ' ClAy ');
    final request = requests.single;
    expect(request.url.path, '/rest/v1/boutique');
    expect(request.url.queryParameters['statut'], 'eq.approuvee');
    expect(request.url.queryParameters['nom'], 'ilike.%ClAy%');
    expect(page.items.single.city, 'Fes');
    final boutique = await boutiques.getBoutiqueById(8);
    expect(boutique?.name, 'Clay studio');
    expect(requests.last.url.queryParameters['statut'], 'eq.approuvee');

    respond = () => _json([categoryRow(3)]);
    final categories = await CategoryService(client).getCategories();
    expect(requests.last.url.path, '/rest/v1/categorie');
    expect(categories.single.name, 'Ceramics');
  });

  test('uses visibility checks for details and boutique products', () async {
    final products = ProductService(client);
    respond = () => _json([
      {...productRow(11), 'boutique': boutiqueRow(8)},
    ]);
    final details = await products.getProductById(11);
    expect(details?.product.id, 11);
    expect(details?.boutique.id, 8);
    expect(requests.single.url.queryParameters['actif'], 'eq.true');
    expect(
      requests.single.url.queryParameters['boutique.statut'],
      'eq.approuvee',
    );

    respond = () => _json([]);
    final page = await products.getProductsForBoutique(8);
    expect(requests.last.url.queryParameters['boutique_id'], 'eq.8');
    expect(requests.last.url.queryParameters['actif'], 'eq.true');
    expect(page.items, isEmpty);
    expect(await products.getProductById(999), isNull);
    expect(await BoutiqueService(client).getBoutiqueById(999), isNull);
  });

  test(
    'returns a safe failure for transport and malformed responses',
    () async {
      final service = CategoryService(client);
      respond = () => throw http.ClientException('Private diagnostics');
      await expectLater(
        service.getCategories(),
        throwsA(CatalogueFailure.unavailable),
      );
      respond = () => _json([
        {'id': 1},
      ]);
      await expectLater(
        service.getCategories(),
        throwsA(CatalogueFailure.unavailable),
      );
    },
  );
}

http.Response _json(Object value) => http.Response(
  jsonEncode(value),
  200,
  headers: {'content-type': 'application/json'},
);
