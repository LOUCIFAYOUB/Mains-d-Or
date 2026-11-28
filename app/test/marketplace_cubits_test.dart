import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:main_dor/data/service/address_service.dart';
import 'package:main_dor/data/service/cart_service.dart';
import 'package:main_dor/data/service/order_service.dart';
import 'package:main_dor/domain/model/address.dart';
import 'package:main_dor/domain/model/cart.dart';
import 'package:main_dor/domain/model/marketplace_failure.dart';
import 'package:main_dor/domain/model/marketplace_images.dart';
import 'package:main_dor/domain/model/marketplace_order.dart';
import 'package:main_dor/presentation/auth/auth_cubit.dart';
import 'package:main_dor/presentation/marketplace/feature_cubits.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'support/fake_auth_service.dart';

import 'package:main_dor/presentation/marketplace/marketplace_cubit.dart';

const _time = '2026-11-25T11:00:00Z';

class _Orders extends Fake implements OrderService {
  int checkouts = 0;
  int reads = 0;
  MarketplaceFailure? checkoutFailure;
  Completer<void>? pending;

  @override
  Future<List<MarketplaceOrder>> history({int? afterId}) async {
    reads++;
    return [];
  }

  @override
  Future<void> checkout(int addressId) async {
    checkouts++;
    await pending?.future;
    if (checkoutFailure case final failure?) throw failure;
  }
}

class _Cart extends Fake implements CartService {
  int reads = 0;
  int removals = 0;
  Cart? cart = Cart.fromJson(
    {'id': 1, 'client_id': 'fixture', 'created_at': _time, 'updated_at': _time},
    [
      CartItem.fromJson({
        'id': 3,
        'panier_id': 1,
        'produit_id': 12,
        'quantite': 2,
        'created_at': _time,
        'updated_at': _time,
        'produit': {
          'id': 12,
          'nom': 'Clay bowl',
          'prix': '12.75',
          'stock': 3,
          'actif': true,
        },
      }),
    ],
  );

  @override
  Future<Cart?> getCart() async {
    reads++;
    return cart;
  }

  @override
  Future<void> remove(int productId) async {
    removals++;
  }
}

class _Addresses extends Fake implements AddressService {
  List<Address> addresses = [
    Address.fromJson({
      'id': 9,
      'client_id': 'fixture',
      'created_at': _time,
      'updated_at': _time,
      'libelle': 'Home',
      'nom_destinataire': 'Buyer',
      'rue': 'Lane',
      'ville': 'Fes',
      'telephone': '0600000000',
      'pays': 'Maroc',
      'code_postal': null,
    }),
  ];

  @override
  Future<List<Address>> list() async => addresses;

  @override
  Future<void> delete(int id) async {
    addresses = addresses.where((item) => item.id != id).toList();
  }
}

void main() {
  late FakeAuthService authService;
  late AuthCubit auth;

  setUp(() {
    authService = FakeAuthService()..currentUser = FakeAuthService.user;
    auth = AuthCubit(authService);
  });

  tearDown(() async {
    await auth.close();
    await authService.events.close();
  });

  test('latest refresh wins when the first response finishes last', () async {
    final slow = Completer<int>();
    final fast = Completer<int>();
    var count = 0;
    final cubit = MarketplaceCubit<int>(
      () => ++count == 1 ? slow.future : fast.future,
    );
    addTearDown(cubit.close);
    final first = cubit.refresh();
    expect(cubit.state.status, MarketplaceStatus.loading);
    final second = cubit.refresh();
    fast.complete(2);
    await second;
    slow.complete(1);
    await first;
    expect(cubit.state.data, 2);
  });

  test('reports success of a mutation separately from failed reload', () async {
    final cubit = MarketplaceCubit<int>(
      () async => throw MarketplaceFailure.unavailable,
    );
    addTearDown(cubit.close);
    await cubit.submit(() async {});
    expect(cubit.state.status, MarketplaceStatus.error);
    expect(cubit.state.failure, MarketplaceFailure.unavailable);
    expect(cubit.state.mutationCompleted, isTrue);
    expect(cubit.state.isSubmitting, isFalse);
  });

  test(
    'ignores unavailable address selections and clears a deleted selection',
    () async {
      final cubit = AddressCubit(_Addresses(), auth);
      addTearDown(cubit.close);
      await cubit.refresh();
      cubit.select(8);
      expect(cubit.state.data?.selectedId, isNull);
      cubit.select(9);
      expect(cubit.state.data?.selectedId, 9);
      await cubit.delete(9);
      expect(cubit.state.data?.addresses, isEmpty);
      expect(cubit.state.data?.selectedId, isNull);
    },
  );

  test(
    'checkout submits once and refreshes both cart and order history',
    () async {
      final orders = _Orders()..pending = Completer<void>();
      final cartService = _Cart();
      final history = OrderHistoryCubit(orders, auth);
      final cart = CartCubit(cartService, auth);
      final checkout = CheckoutCubit(orders, auth, cart, history);
      addTearDown(checkout.close);
      addTearDown(cart.close);
      addTearDown(history.close);
      await cart.refresh();

      final first = checkout.checkout(9);
      expect(checkout.state.isSubmitting, isTrue);
      await checkout.checkout(9);
      expect(orders.checkouts, 1);
      await cart.remove(12);
      expect(cartService.removals, 0);
      expect(cart.state.failure, MarketplaceFailure.requestInProgress);
      cartService.cart = null;
      orders.pending!.complete();
      await first;

      expect(checkout.state.mutationCompleted, isTrue);
      expect(cart.state.data, isNull);
      expect(cartService.reads, 2);
      expect(orders.reads, 1);
    },
  );

  test(
    'checkout reconciles a network failure and never repeats the write',
    () async {
      final orders = _Orders()
        ..checkoutFailure = MarketplaceFailure.unavailable;
      final cartService = _Cart();
      final history = OrderHistoryCubit(orders, auth);
      final cart = CartCubit(cartService, auth);
      final checkout = CheckoutCubit(orders, auth, cart, history);
      addTearDown(checkout.close);
      addTearDown(cart.close);
      addTearDown(history.close);
      await cart.refresh();
      await checkout.checkout(9);

      expect(checkout.state.failure, MarketplaceFailure.unavailable);
      expect(checkout.state.mutationCompleted, isFalse);
      expect(orders.checkouts, 1);
      expect(cartService.reads, 2);
      expect(orders.reads, 1);
    },
  );

  test(
    'checkout rejects a missing cart before making the order request',
    () async {
      final orders = _Orders();
      final history = OrderHistoryCubit(orders, auth);
      final cart = CartCubit(_Cart()..cart = null, auth);
      final checkout = CheckoutCubit(orders, auth, cart, history);
      addTearDown(checkout.close);
      addTearDown(cart.close);
      addTearDown(history.close);
      await cart.refresh();
      await checkout.checkout(9);
      expect(checkout.state.failure, MarketplaceFailure.emptyCart);
      expect(orders.checkouts, 0);
    },
  );

  test(
    'image limits validate local type and size without a storage bucket',
    () {
      const limits = ImageLimits(mimeTypes: {'image/png'}, maxBytes: 3);
      limits.validate((bytes: Uint8List(3), mimeType: 'image/png'));
      expect(
        () => limits.validate((bytes: Uint8List(4), mimeType: 'image/png')),
        throwsA(MarketplaceFailure.invalidInput),
      );
      expect(
        () => limits.validate((bytes: Uint8List(1), mimeType: 'image/jpeg')),
        throwsA(MarketplaceFailure.invalidInput),
      );
    },
  );

  test('account switch clears private data and discards a late read', () async {
    final pending = Completer<int>();
    var reads = 0;
    final cubit = MarketplaceCubit<int>(() async {
      if (++reads == 1) return 77;
      return pending.future;
    }, auth: auth);
    addTearDown(cubit.close);
    await cubit.refresh();
    expect(cubit.state.data, 77);
    final lateRead = cubit.refresh();
    final other = User.fromJson({
      ...FakeAuthService.user.toJson(),
      'id': '00000000-0000-4000-8000-000000000002',
    })!;
    authService.currentUser = other;
    authService.events.add(
      AuthState(
        AuthChangeEvent.signedIn,
        Session(accessToken: 'fixture', tokenType: 'bearer', user: other),
      ),
    );
    await Future<void>.delayed(Duration.zero);
    expect(cubit.state.data, isNull);
    expect(cubit.state.status, MarketplaceStatus.initial);
    pending.complete(78);
    await lateRead;
    expect(cubit.state.data, isNull);
  });

  test(
    'logout discards pending writes, denies new ones and close cancels updates',
    () async {
      final cubit = MarketplaceCubit<int>(() async => 5, auth: auth);
      await cubit.refresh();
      final pending = Completer<void>();
      final write = cubit.submit(() => pending.future);
      await auth.signOut();
      await Future<void>.delayed(Duration.zero);
      expect(cubit.state.data, isNull);
      expect(cubit.state.isSubmitting, isFalse);
      await cubit.submit(
        () async => fail('A signed-out write reached the service'),
      );
      expect(cubit.state.failure, MarketplaceFailure.unauthenticated);
      pending.complete();
      await write;
      expect(cubit.state.mutationCompleted, isFalse);
      await cubit.close();
      await auth.signIn(email: 'fixture@example.test', password: 'fixture');
      expect(cubit.isClosed, isTrue);
    },
  );

  test('an authorization failure removes previously cached data', () async {
    var verified = true;
    final cubit = MarketplaceCubit<int>(() async {
      if (!verified) throw MarketplaceFailure.forbidden;
      return 5;
    }, auth: auth);
    addTearDown(cubit.close);
    await cubit.refresh();
    expect(cubit.state.data, 5);
    verified = false;
    await cubit.refresh();
    expect(cubit.state.failure, MarketplaceFailure.forbidden);
    expect(cubit.state.data, isNull);
  });
}
