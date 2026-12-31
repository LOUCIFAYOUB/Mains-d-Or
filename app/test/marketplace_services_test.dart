import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:main_dor/data/service/address_service.dart';
import 'package:main_dor/data/service/reviewed_contract.dart';
import 'package:main_dor/data/repository/account_repository.dart';
import 'package:main_dor/data/service/admin_service.dart';
import 'package:main_dor/data/service/artisan_service.dart';
import 'package:main_dor/data/service/cart_service.dart';
import 'package:main_dor/data/service/notification_service.dart';
import 'package:main_dor/data/service/order_service.dart';
import 'package:main_dor/data/service/review_service.dart';
import 'package:main_dor/domain/model/address.dart';
import 'package:main_dor/domain/model/marketplace_failure.dart';
import 'package:main_dor/domain/model/marketplace_images.dart';
import 'package:main_dor/domain/model/marketplace_order.dart';
import 'package:main_dor/domain/model/profile.dart';
import 'package:main_dor/data/service/profile_service.dart';
import 'package:main_dor/domain/model/boutique.dart';
import 'package:main_dor/domain/model/product.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'support/catalogue_rows.dart';

const _uid = 'aaf24dd6-b7aa-41ff-b143-57c0f3c8d7be';
const _time = '2026-11-25T11:00:00Z';
const _input = AddressInput(
  label: ' Home ',
  recipient: ' Buyer ',
  street: ' Lane ',
  city: ' Fes ',
  phone: ' 0600000000 ',
);

Map<String, dynamic> _address() => {
  'id': 9,
  'client_id': _uid,
  ..._input.toPayload(),
  'created_at': _time,
  'updated_at': _time,
};

Map<String, dynamic> _order() => {
  'id': 14,
  'client_id': _uid,
  'boutique_id': 8,
  'montant_total': '25.50',
  'statut': 'en_attente',
  'adresse_livraison': _input.toPayload(),
  'created_at': _time,
  'updated_at': _time,
  'ligne_commande': [
    {
      'id': 1,
      'commande_id': 14,
      'produit_id': 12,
      'nom_produit': 'Saved name',
      'prix_unitaire': '12.75',
      'quantite': 2,
      'created_at': _time,
    },
  ],
};

String _jwt() {
  String encode(Map<String, dynamic> data) =>
      base64Url.encode(utf8.encode(jsonEncode(data))).replaceAll('=', '');
  final expiry =
      DateTime.now().add(const Duration(hours: 1)).millisecondsSinceEpoch ~/
      1000;
  return '${encode({'alg': 'HS256', 'typ': 'JWT'})}.${encode({'exp': expiry})}.fixture';
}

void main() {
  late SupabaseClient client;
  late List<http.Request> requests;
  late http.Response Function(http.Request request) respond;

  http.Response json(
    http.Request request,
    Object? body, {
    int status = 200,
    Map<String, String>? headers,
  }) => http.Response(
    jsonEncode(body),
    status,
    request: request,
    headers: {'content-type': 'application/json', ...?headers},
  );

  Future<void> signIn() => client.auth.setInitialSession(
    jsonEncode({
      'access_token': _jwt(),
      'token_type': 'bearer',
      'refresh_token': 'fake-refresh',
      'expires_in': 3600,
      'user': {
        'id': _uid,
        'aud': 'authenticated',
        'app_metadata': {},
        'user_metadata': {},
        'created_at': _time,
      },
    }),
  );

  setUp(() {
    requests = [];
    respond = (request) => json(request, []);
    client = SupabaseClient(
      'https://marketplace.example.test',
      'local-test-key',
      authOptions: const AuthClientOptions(autoRefreshToken: false),
      httpClient: MockClient((request) async {
        requests.add(request);
        return respond(request);
      }),
    );
  });
  tearDown(() => client.dispose());

  test(
    'hosted capabilities require matching project and verified user',
    () async {
      await signIn();
      expect(ReviewedContract.hosted(client, _uid).enabled, isEmpty);
      await client.dispose();
      client = SupabaseClient(
        'https://cizvigmaxcycxqfdrcoi.supabase.co',
        'mock',
        authOptions: const AuthClientOptions(autoRefreshToken: false),
        httpClient: MockClient(
          (_) async => throw StateError('Unexpected network'),
        ),
      );
      expect(ReviewedContract.hosted(client, _uid).enabled, isEmpty);
      await signIn();
      expect(ReviewedContract.hosted(client, null).enabled, isEmpty);
      expect(ReviewedContract.hosted(client, 'other').enabled, isEmpty);
      expect(
        ReviewedContract.hosted(client, _uid).enabled,
        containsAll(Capability.values),
      );
    },
  );

  test('account summary works before avatar rollout', () async {
    await signIn();
    respond = (request) => json(request, {
      'id': _uid,
      'nom': 'Buyer',
      'created_at': _time,
      'role': 'client',
    });
    final account = await AccountRepository(ReviewedContract(client)).read();
    expect(account.profile.name, 'Buyer');
    expect(account.avatar, isNull);
    expect(requests.single.url.path, '/rest/v1/profile');
  });

  test('account repository cannot change sessions', () async {
    final stale = AccountRepository(ReviewedContract(client));
    await signIn();
    await expectLater(
      stale.read(),
      throwsA(MarketplaceFailure.unauthenticated),
    );
    expect(requests, isEmpty);
  });

  test('reviewed operations default closed without HTTP', () async {
    await signIn();
    final service = ReviewedContract(client);
    for (final call in <Future<dynamic> Function()>[
      () => service.cancel(1),
      () => service.rename('Customer'),
      service.avatar,
      () => service.changeAvatar(null),
      () => service.changeCatalogueImage((
        kind: ImageTargetKind.product,
        id: 1,
      ), null),
    ]) {
      await expectLater(call(), throwsA(MarketplaceFailure.contractRequired));
    }
    expect(requests, isEmpty);
  });

  test('verified RPCs submit only their contracted arguments', () async {
    await signIn();
    final service = ReviewedContract(client, {
      Capability.name,
      Capability.cancellation,
    });
    respond = (request) => json(request, null);
    await service.rename(' Buyer ');
    await service.cancel(14);
    expect(requests.first.url.path, '/rest/v1/rpc/modifier_mon_nom');
    expect(jsonDecode(requests.first.body), {'p_nom': 'Buyer'});
    expect(requests.last.url.path, '/rest/v1/rpc/annuler_ma_commande');
    expect(jsonDecode(requests.last.body), {'p_commande_id': 14});
    await expectLater(
      service.cancel(0),
      throwsA(MarketplaceFailure.invalidInput),
    );
    await expectLater(
      service.rename(' '),
      throwsA(MarketplaceFailure.invalidInput),
    );
    expect(requests, hasLength(2));
  });

  test(
    'guest protected cart, checkout and review mutations send no requests',
    () async {
      await expectLater(
        CartService(client).add(12, 1),
        throwsA(MarketplaceFailure.unauthenticated),
      );
      await expectLater(
        OrderService(client).checkout(9),
        throwsA(MarketplaceFailure.unauthenticated),
      );
      await expectLater(
        ReviewService(client).add(8, 4),
        throwsA(MarketplaceFailure.unauthenticated),
      );
      expect(requests, isEmpty);
    },
  );

  test('unauthenticated address and cart calls send no requests', () async {
    await expectLater(
      AddressService(client).list(),
      throwsA(MarketplaceFailure.unauthenticated),
    );
    await expectLater(
      CartService(client).getCart(),
      throwsA(MarketplaceFailure.unauthenticated),
    );
    expect(requests, isEmpty);
  });

  test(
    'address payload trims values and uses only current account ownership',
    () async {
      await signIn();
      respond = (r) => json(
        r,
        r.method == 'POST' ? _address() : [_address()],
        status: r.method == 'POST' ? 201 : 200,
      );
      final service = AddressService(client);
      expect((await service.list()).single.details.city, 'Fes');
      expect(requests.first.url.queryParameters['client_id'], 'eq.$_uid');

      expect((await service.add(_input)).id, 9);
      final body = jsonDecode(requests.last.body) as Map<String, dynamic>;
      expect(body['client_id'], _uid);
      expect(body['libelle'], 'Home');
      expect(body['code_postal'], isNull);

      await expectLater(
        service.edit(9, _input),
        throwsA(MarketplaceFailure.contractRequired),
      );
      await service.delete(9);
      expect(requests.last.method, 'DELETE');
      expect(requests.last.url.queryParameters['id'], 'eq.9');
      expect(requests.last.url.queryParameters['client_id'], 'eq.$_uid');
    },
  );

  test(
    'zero affected address edit is unavailable after enabled grant',
    () async {
      await signIn();
      await expectLater(
        AddressService(client, canEdit: true).edit(9, _input),
        throwsA(MarketplaceFailure.missing),
      );
      expect(requests.single.method, 'PATCH');
      expect(jsonDecode(requests.single.body), isNot(contains('client_id')));
    },
  );

  test(
    'cart uses owner scope, nested reads, current price and stock',
    () async {
      await signIn();
      final service = CartService(client);
      final empty = (await service.getCart())!;
      expect(empty.id, isNull);
      expect(empty.items, isEmpty);
      expect(empty.estimatedTotal, 0);
      respond = (r) => json(r, [
        {
          'id': 1,
          'client_id': _uid,
          'created_at': _time,
          'updated_at': _time,
          'ligne_panier': [
            {
              'id': 3,
              'panier_id': 1,
              'produit_id': 12,
              'quantite': 2,
              'created_at': _time,
              'updated_at': _time,
              'produit': productRow(12, price: '12.75'),
            },
          ],
        },
      ]);
      final cart = (await service.getCart())!;
      expect(cart.estimatedTotal, 25.5);
      expect(cart.items.single.isAvailable, isTrue);
      expect(requests.last.url.queryParameters['client_id'], 'eq.$_uid');
    },
  );

  test('cart uses only RPCs, validates quantity and classifies missing cart and stock', () async {
    await signIn();
    final service = CartService(client);
    await expectLater(
      service.add(12, 0),
      throwsA(MarketplaceFailure.invalidInput),
    );
    expect(requests, isEmpty);
    respond = (r) => json(r, {
      'code': 'P0001',
      'message': 'Panier introuvable',
    }, status: 400);
    await expectLater(
      service.add(12, 1),
      throwsA(MarketplaceFailure.missingCart),
    );
    expect(requests.single.url.path, '/rest/v1/rpc/ajouter_au_panier');
    expect(jsonDecode(requests.single.body), {
      'p_produit_id': 12,
      'p_quantite': 1,
    });
    respond = (r) =>
        json(r, {'code': 'P0001', 'message': 'Stock insuffisant'}, status: 400);
    await expectLater(
      service.setQuantity(12, 99),
      throwsA(MarketplaceFailure.insufficientStock),
    );
    respond = (r) => http.Response('', 204, request: r);
    await service.remove(12);
    expect(requests.last.url.path, '/rest/v1/rpc/supprimer_du_panier');
  });

  test(
    'enabled fixture edits constrain stock, availability and price payloads',
    () async {
      await signIn();
      respond = (r) {
        if (r.url.path.endsWith('/profile')) {
          return json(r, [
            {'role': 'artisan'},
          ]);
        }
        if (r.url.path.endsWith('/boutique')) {
          return json(r, [
            {'statut': 'approuvee'},
          ]);
        }
        return json(r, [productRow(21)]);
      };
      final s = ArtisanService(
        client,
        canEditProducts: true,
        canChangeStock: true,
        canChangeAvailability: true,
      );
      await expectLater(
        s.setStock(21, 8, -1),
        throwsA(MarketplaceFailure.invalidInput),
      );
      await s.setStock(21, 8, 0);
      expect(jsonDecode(requests.last.body), {'stock': 0});
      for (final active in [false, true]) {
        await s.setAvailability(21, 8, active);
        expect(jsonDecode(requests.last.body), {'actif': active});
      }
      await s.editProduct(
        id: 21,
        boutiqueId: 8,
        categoryId: 1,
        name: 'Bowl',
        price: 12,
      );
      expect(jsonDecode(requests.last.body)['prix'], 12);
      expect(requests.last.url.queryParameters['boutique_id'], 'eq.8');
    },
  );
  test(
    'fixture address and boutique edits preserve ownership filters',
    () async {
      await signIn();
      respond = (r) => json(r, [_address()]);
      await AddressService(client, canEdit: true).edit(9, _input);
      expect(requests.last.url.queryParameters['client_id'], 'eq.$_uid');
      respond = (r) => r.url.path.endsWith('/profile')
          ? json(r, [
              {'role': 'artisan'},
            ])
          : json(r, [boutiqueRow(8)]);
      await ArtisanService(
        client,
        canEditBoutique: true,
      ).editBoutique(id: 8, name: ' Clay ', city: ' Fes ');
      expect(requests.last.url.queryParameters['artisan_id'], 'eq.$_uid');
      expect(jsonDecode(requests.last.body), {
        'nom': 'Clay',
        'ville': 'Fes',
        'description': null,
      });
    },
  );
  test('order detail reads saved amounts and address, checkout sends only address ID', () async {
    await signIn();
    final service = OrderService(client);
    respond = (r) => r.method == 'POST'
        ? http.Response('', 204, request: r)
        : json(r, [_order()]);
    final details = (await service.details(14))!;
    expect(details.order.status, OrderStatus.pending);
    expect(details.order.total, 25.5);
    expect(details.order.address.city, 'Fes');
    expect(details.items.single.name, 'Saved name');
    expect(requests.last.url.queryParameters['client_id'], 'eq.$_uid');
    await service.checkout(9);
    expect(requests.last.url.path, '/rest/v1/rpc/valider_panier');
    expect(jsonDecode(requests.last.body), {'p_adresse_id': 9});
  });

  test(
    'artisan transitions validate state and use the authorized RPC',
    () async {
      await signIn();
      respond = (r) => r.url.path.endsWith('/profile')
          ? json(r, [
              {'role': 'artisan'},
            ])
          : http.Response('', 204, request: r);
      final service = OrderService(client);
      final order = MarketplaceOrder.fromJson(_order());
      await expectLater(
        service.changeStatus(
          order,
          OrderStatus.delivered,
          role: UserRole.artisan,
        ),
        throwsA(MarketplaceFailure.invalidTransition),
      );
      expect(requests.single.url.path, '/rest/v1/profile');
      await service.changeStatus(
        order,
        OrderStatus.confirmed,
        role: UserRole.artisan,
      );
      expect(requests.last.url.path, '/rest/v1/rpc/changer_statut_commande');
      expect(jsonDecode(requests.last.body), {
        'p_commande_id': 14,
        'p_nouveau_statut': 'confirmee',
      });
    },
  );

  test(
    'role and owned boutique checks stop foreign resource requests',
    () async {
      await signIn();
      respond = (r) => json(r, [
        {'role': 'client'},
      ]);
      await expectLater(
        AdminService(client).approve(8),
        throwsA(MarketplaceFailure.forbidden),
      );
      expect(requests.single.url.path, '/rest/v1/profile');
      respond = (r) => json(
        r,
        r.url.path.endsWith('/profile')
            ? [
                {'role': 'artisan'},
              ]
            : [],
      );
      await expectLater(
        ArtisanService(client).products(8),
        throwsA(MarketplaceFailure.missing),
      );
      expect(requests.last.url.queryParameters['artisan_id'], 'eq.$_uid');
      expect(requests.any((r) => r.url.path.endsWith('/produit')), isFalse);
    },
  );

  test(
    'admin approval and refusal send status values through RPC only',
    () async {
      await signIn();
      respond = (r) => r.url.path.endsWith('/profile')
          ? json(r, [
              {'role': 'admin'},
            ])
          : http.Response('', 204, request: r);
      final admin = AdminService(client);
      await admin.approve(8);
      expect(requests.last.url.path, '/rest/v1/rpc/traiter_boutique');
      expect(jsonDecode(requests.last.body), {
        'p_boutique_id': 8,
        'p_statut': 'approuvee',
      });
      await admin.refuse(10);
      expect(jsonDecode(requests.last.body), {
        'p_boutique_id': 10,
        'p_statut': 'refusee',
      });
    },
  );

  test(
    'reviews enforce rating, use own eligibility and map duplicate insert',
    () async {
      await signIn();
      final reviews = ReviewService(client);
      await expectLater(
        reviews.add(8, 6),
        throwsA(MarketplaceFailure.invalidInput),
      );
      expect(requests, isEmpty);
      respond = (r) => json(r, false);
      expect(await reviews.isEligible(8), isFalse);
      expect(jsonDecode(requests.last.body), {
        'p_client_id': _uid,
        'p_produit_id': 8,
      });
      respond = (r) =>
          json(r, {'code': '23505', 'message': 'Duplicate'}, status: 409);
      await expectLater(
        reviews.add(8, 4),
        throwsA(MarketplaceFailure.conflict),
      );
    },
  );

  test(
    'notification count is scoped and mutation sends only est_lue',
    () async {
      await signIn();
      respond = (r) => r.method == 'PATCH'
          ? json(r, [
              {'id': 1},
            ])
          : json(
              r,
              [
                {'id': 1},
              ],
              status: 206,
              headers: {'content-range': '0-0/3'},
            );
      final notifications = NotificationService(client, canMarkRead: true);
      expect(await notifications.unreadCount(), 3);
      expect(requests.last.url.queryParameters['utilisateur_id'], 'eq.$_uid');
      expect(requests.last.url.queryParameters['est_lue'], 'eq.false');
      await notifications.markRead(1);
      expect(jsonDecode(requests.last.body), {'est_lue': true});
      expect(requests.last.url.queryParameters['utilisateur_id'], 'eq.$_uid');
    },
  );

  test(
    'expired credentials and HTTP errors map to typed safe failures',
    () async {
      await signIn();
      respond = (r) => json(r, {
        'code': 'PGRST301',
        'message': 'Raw diagnostic',
      }, status: 401);
      await expectLater(
        AddressService(client).list(),
        throwsA(MarketplaceFailure.unauthenticated),
      );
      respond = (r) => json(r, {
        'code': '99999',
        'message': 'Raw network data',
      }, status: 500);
      await expectLater(
        AddressService(client).list(),
        throwsA(MarketplaceFailure.unavailable),
      );
    },
  );

  test(
    'profile reads are scoped and reject mismatched or malformed records',
    () async {
      await signIn();
      final profiles = ProfileService(client);
      expect(await profiles.getCurrentProfile(), isNull);
      expect(requests.last.url.queryParameters['id'], 'eq.$_uid');
      respond = (r) => json(r, [
        {'id': _uid, 'nom': 'Test user', 'role': null, 'created_at': _time},
      ]);
      expect((await profiles.getCurrentProfile())?.role, isNull);
      respond = (r) => json(r, [
        {'id': 'foreign', 'nom': 'Other', 'role': 'admin', 'created_at': _time},
      ]);
      await expectLater(profiles.getCurrentProfile(), throwsFormatException);
      respond = (r) => json(r, [
        {
          'id': _uid,
          'nom': 'Test user',
          'role': 'client',
          'created_at': 'bad date',
        },
      ]);
      await expectLater(profiles.getCurrentProfile(), throwsFormatException);
    },
  );

  test(
    'artisan boutique creation sends only pending status and own identity',
    () async {
      await signIn();
      respond = (r) => r.url.path.endsWith('/profile')
          ? json(r, [
              {'role': 'artisan'},
            ])
          : json(r, {...boutiqueRow(8), 'statut': 'en_attente'}, status: 201);
      final artisan = ArtisanService(client);
      final shop = await artisan.requestBoutique(
        name: ' Clay Studio ',
        city: ' Fes ',
      );
      expect(shop.status, BoutiqueStatus.pending);
      expect(jsonDecode(requests.last.body), {
        'nom': 'Clay Studio',
        'ville': 'Fes',
        'description': null,
        'artisan_id': _uid,
        'statut': 'en_attente',
      });
      await expectLater(
        artisan.editBoutique(id: 8, name: 'Clay Studio', city: 'Fes'),
        throwsA(MarketplaceFailure.contractRequired),
      );
      expect(requests.where((r) => r.method == 'PATCH'), isEmpty);
    },
  );

  test(
    'artisan product creation checks approved owned shop and validates price',
    () async {
      await signIn();
      var approved = false;
      respond = (r) {
        if (r.url.path.endsWith('/profile')) {
          return json(r, [
            {'role': 'artisan'},
          ]);
        }
        if (r.url.path.endsWith('/boutique')) {
          return json(r, [
            {'statut': approved ? 'approuvee' : 'en_attente'},
          ]);
        }
        return json(r, productRow(21), status: 201);
      };
      final artisan = ArtisanService(client);
      Future<Product> add(num price) => artisan.addProduct(
        boutiqueId: 8,
        categoryId: 3,
        name: 'Clay bowl',
        price: price,
        stock: 2,
      );
      await expectLater(add(0), throwsA(MarketplaceFailure.invalidInput));
      await expectLater(add(12.5), throwsA(MarketplaceFailure.forbidden));
      expect(requests.where((r) => r.method == 'POST'), isEmpty);
      approved = true;
      expect((await add(12.5)).id, 21);
      final body = jsonDecode(requests.last.body) as Map<String, dynamic>;
      expect(body['boutique_id'], 8);
      expect(body['stock'], 2);
      expect(body.containsKey('actif'), isFalse);
    },
  );

  test(
    'admin reads pending requests with cursor and supervises products',
    () async {
      await signIn();
      respond = (r) => switch (r.url.pathSegments.last) {
        'profile' => json(r, [
          {'role': 'admin'},
        ]),
        'boutique' => json(r, [
          {...boutiqueRow(8), 'statut': 'en_attente'},
        ]),
        _ => json(r, [productRow(21)]),
      };
      final admin = AdminService(client);
      expect(
        (await admin.pendingBoutiques(afterId: 7)).single.status,
        BoutiqueStatus.pending,
      );
      expect(requests.last.url.queryParameters['statut'], 'eq.en_attente');
      expect(requests.last.url.queryParameters['id'], 'gt.7');
      expect((await admin.boutiqueDetails(8))?.id, 8);
      expect((await admin.products()).single.id, 21);
    },
  );

  test('review and notification reads parse nullable fields and reject malformed rows', () async {
    final review = {
      'id': 14,
      'client_id': _uid,
      'produit_id': 8,
      'note': 5,
      'commentaire': null,
      'created_at': _time,
      'updated_at': _time,
    };
    respond = (r) => json(r, [review]);
    final reviews = ReviewService(client);
    expect((await reviews.list(8, afterId: 20)).single.comment, isNull);
    expect(requests.last.url.queryParameters['id'], 'lt.20');
    await expectLater(
      reviews.list(0),
      throwsA(MarketplaceFailure.invalidInput),
    );

    await signIn();
    respond = (r) => json(r, [
      {
        'id': 12,
        'utilisateur_id': _uid,
        'titre': 'Order',
        'message': 'Fixture',
        'type': 'fixture',
        'reference_id': null,
        'est_lue': false,
        'created_at': _time,
      },
    ]);
    final notifications = NotificationService(client);
    final notification = (await notifications.list(unreadOnly: true)).single;
    expect(notification.referenceId, isNull);
    expect(notification.isRead, isFalse);
    expect(requests.last.url.queryParameters['est_lue'], 'eq.false');
    await expectLater(
      notifications.markRead(12),
      throwsA(MarketplaceFailure.contractRequired),
    );
    respond = (r) => json(r, [
      {'id': 12},
    ]);
    await expectLater(
      notifications.list(),
      throwsA(MarketplaceFailure.invalidResponse),
    );
  });
}
