import '../../data/service/address_service.dart';
import '../../data/service/conversion_service.dart';
import '../../data/service/admin_service.dart';
import '../../data/service/artisan_service.dart';
import '../../data/service/cart_service.dart';
import '../../data/service/notification_service.dart';
import '../../data/service/order_service.dart';
import '../../data/service/review_service.dart';
import '../../data/service/reviewed_contract.dart';
import '../../domain/model/address.dart';
import '../../domain/model/boutique.dart';
import '../../domain/model/cart.dart';
import '../../domain/model/marketplace_failure.dart';
import '../../domain/model/marketplace_notification.dart';
import '../../domain/model/marketplace_order.dart';
import '../../domain/model/product.dart';
import '../../domain/model/profile.dart';
import '../../domain/model/review.dart';
import '../auth/auth_cubit.dart';
import 'marketplace_cubit.dart';

typedef AddressBook = ({List<Address> addresses, int? selectedId});

class AddressCubit extends MarketplaceCubit<AddressBook> {
  AddressCubit(this._service, AuthCubit auth)
    : super(
        () async => (addresses: await _service.list(), selectedId: null),
        auth: auth,
      );
  final AddressService _service;

  @override
  Future<AddressBook> read() async {
    final rows = await _service.list();
    final selected = state.data?.selectedId;
    return (
      addresses: rows,
      selectedId: rows.any((r) => r.id == selected) ? selected : null,
    );
  }

  void select(int id) {
    final book = state.data;
    if (isClosed ||
        state.isSubmitting ||
        book == null ||
        !book.addresses.any((a) => a.id == id)) {
      return;
    }
    emit(
      MarketplaceState(
        status: state.status,
        failure: state.failure,
        data: (addresses: book.addresses, selectedId: id),
      ),
    );
  }

  Future<void> add(AddressInput input) => submit(() async {
    await _service.add(input);
  });
  Future<void> edit(int id, AddressInput input) => submit(() async {
    await _service.edit(id, input);
  });
  Future<void> delete(int id) => submit(() => _service.delete(id));
}

class CartCubit extends MarketplaceCubit<Cart?> {
  CartCubit(this._service, AuthCubit auth)
    : super(_service.getCart, auth: auth);
  final CartService _service;
  bool _checkoutInProgress = false;

  Future<void> _duringCheckout(Future<void> Function() action) async {
    if (_checkoutInProgress) throw MarketplaceFailure.requestInProgress;
    _checkoutInProgress = true;
    try {
      await action();
    } finally {
      _checkoutInProgress = false;
    }
  }

  Future<void> _change(Future<void> Function() action) => submit(() {
    if (_checkoutInProgress) throw MarketplaceFailure.requestInProgress;
    return action();
  });

  Future<void> add(int id, int quantity) =>
      _change(() => _service.add(id, quantity));
  Future<void> setQuantity(int id, int quantity) =>
      _change(() => _service.setQuantity(id, quantity));
  Future<void> remove(int id) => _change(() => _service.remove(id));
}

class OrderHistoryCubit extends MarketplaceCubit<List<MarketplaceOrder>> {
  OrderHistoryCubit(OrderService service, AuthCubit auth)
    : super(service.history, auth: auth);
  OrderHistoryCubit.received(
    OrderService service,
    AuthCubit auth,
    int boutiqueId,
  ) : super(() => service.received(boutiqueId), auth: auth);
  OrderHistoryCubit.admin(OrderService service, AuthCubit auth)
    : super(service.supervise, auth: auth);
}

class OrderDetailsCubit extends MarketplaceCubit<OrderDetails?> {
  OrderDetailsCubit(OrderService service, AuthCubit auth, int id)
    : this._(service, auth, UserRole.client, () => service.details(id));

  OrderDetailsCubit.received(
    OrderService service,
    AuthCubit auth,
    int boutiqueId,
    int id,
  ) : this._(
        service,
        auth,
        UserRole.artisan,
        () => service.receivedDetails(boutiqueId, id),
      );

  OrderDetailsCubit.admin(OrderService service, AuthCubit auth, int id)
    : this._(service, auth, UserRole.admin, () => service.superviseDetails(id));

  OrderDetailsCubit._(
    this._service,
    AuthCubit auth,
    this._role,
    Future<OrderDetails?> Function() reader,
  ) : super(reader, auth: auth);
  final OrderService _service;
  final UserRole _role;

  Future<void> cancelPending(ReviewedContract contract) => submit(() async {
    if (_role != UserRole.client) throw MarketplaceFailure.forbidden;
    final order = state.data?.order;
    if (order == null) throw MarketplaceFailure.missing;
    if (order.clientId != contract.account) throw MarketplaceFailure.forbidden;
    if (order.status != OrderStatus.pending) {
      throw MarketplaceFailure.invalidTransition;
    }
    await contract.cancel(order.id);
  });

  Future<void> changeStatus(OrderStatus next) => submit(() async {
    if (_role == UserRole.client) throw MarketplaceFailure.forbidden;
    final details = state.data;
    if (details == null) throw MarketplaceFailure.missing;
    await _service.changeStatus(details.order, next, role: _role);
  });
}

class CheckoutCubit extends MarketplaceCubit<void> {
  CheckoutCubit(this._service, this._auth, this._cart, this._history)
    : super(() async {}, auth: _auth);
  final AuthCubit _auth;
  final OrderService _service;
  final CartCubit _cart;
  final OrderHistoryCubit _history;

  bool _needsRecovery = false;
  bool get needsRecovery => _needsRecovery;
  @override
  void onScopeReset() {
    _needsRecovery = false;
  }

  Future<void> recover() async {
    if (!_needsRecovery ||
        state.isSubmitting ||
        isClosed ||
        _cart._checkoutInProgress ||
        _cart.state.isSubmitting ||
        _history.state.isSubmitting) {
      return;
    }
    final account = _auth.state.user?.id;
    await _cart._duringCheckout(() async {
      await Future.wait([_cart.refresh(), _history.refresh()]);
      if (!isClosed &&
          account == _auth.state.user?.id &&
          _needsRecovery &&
          _cart.state.status == MarketplaceStatus.ready &&
          _history.state.status == MarketplaceStatus.ready) {
        _needsRecovery = false;
        emit(const MarketplaceState(status: MarketplaceStatus.ready));
      }
    });
  }

  Future<void> checkout(int selectedAddressId) => submit(
    () => _cart._duringCheckout(() async {
      if (_needsRecovery) throw MarketplaceFailure.reviewOrders;
      final account = _auth.state.user?.id;
      Future<void> refreshAfterCheckout() async {
        if (!isClosed && _auth.state.user?.id == account) {
          await Future.wait([_cart.refresh(), _history.refresh()]);
        }
      }

      final cart = _cart.state.data;
      if (_cart.state.isSubmitting ||
          _cart.state.status != MarketplaceStatus.ready) {
        throw MarketplaceFailure.unavailable;
      }
      if (cart == null || cart.items.isEmpty) {
        throw MarketplaceFailure.emptyCart;
      }
      if (cart.items.any((item) => !item.isAvailable)) {
        throw MarketplaceFailure.unavailableProduct;
      }
      try {
        await _service.checkout(selectedAddressId);
      } on MarketplaceFailure catch (failure) {
        if (failure == MarketplaceFailure.unavailable ||
            failure == MarketplaceFailure.invalidResponse) {
          if (!isClosed && account == _auth.state.user?.id) {
            _needsRecovery = true;
          }
          await refreshAfterCheckout();
        }
        rethrow;
      }
      await refreshAfterCheckout();
    }),
    reload: false,
  );
}

class ConversionCubit extends MarketplaceCubit<void> {
  ConversionCubit(this.service, this.auth)
    : super(() async {}, auth: auth, resetOnRoleChange: false);
  final ConversionService service;
  final AuthCubit auth;

  Future<void> convert({required bool confirmed}) => submit(() async {
    final account = auth.state.user?.id;
    await service.convert(auth.state, confirmed: confirmed);
    if (account != auth.state.user?.id || isClosed) return;
    await auth.refreshProfile();
    if (auth.state.profile?.role != UserRole.artisan) {
      throw MarketplaceFailure.unavailable;
    }
  }, reload: false);
}

class ArtisanBoutiqueCubit extends MarketplaceCubit<Boutique?> {
  ArtisanBoutiqueCubit(this._service, AuthCubit auth)
    : super(_service.boutique, auth: auth);
  final ArtisanService _service;

  Future<void> request({
    required String name,
    required String city,
    String? description,
  }) => submit(() async {
    await _service.requestBoutique(
      name: name,
      city: city,
      description: description,
    );
  });

  Future<void> edit({
    required int id,
    required String name,
    required String city,
    String? description,
  }) => submit(() async {
    await _service.editBoutique(
      id: id,
      name: name,
      city: city,
      description: description,
    );
  });
}

class ArtisanProductsCubit extends MarketplaceCubit<List<Product>> {
  ArtisanProductsCubit(this._service, AuthCubit auth, this.boutiqueId)
    : super(() => _service.products(boutiqueId), auth: auth);
  final ArtisanService _service;
  final int boutiqueId;

  Future<void> add({
    required int categoryId,
    required String name,
    required num price,
    required int stock,
    String? description,
  }) => submit(() async {
    await _service.addProduct(
      boutiqueId: boutiqueId,
      categoryId: categoryId,
      name: name,
      price: price,
      stock: stock,
      description: description,
    );
  });

  Future<void> edit({
    required int id,
    required int categoryId,
    required String name,
    required num price,
    String? description,
  }) => submit(() async {
    await _service.editProduct(
      id: id,
      boutiqueId: boutiqueId,
      categoryId: categoryId,
      name: name,
      price: price,
      description: description,
    );
  });

  Future<void> setStock(int id, int stock) => submit(() async {
    await _service.setStock(id, boutiqueId, stock);
  });

  Future<void> setAvailability(int id, bool active) => submit(() async {
    await _service.setAvailability(id, boutiqueId, active);
  });
}

class ArtisanDashboardCubit extends MarketplaceCubit<ArtisanDashboard> {
  ArtisanDashboardCubit(
    ArtisanService service,
    AuthCubit auth,
    int id, {
    int threshold = 5,
  }) : super(
         () => service.dashboard(id, lowStockThreshold: threshold),
         auth: auth,
       );
}

class AdminBoutiquesCubit extends MarketplaceCubit<List<Boutique>> {
  AdminBoutiquesCubit(this._service, AuthCubit auth)
    : super(_service.pendingBoutiques, auth: auth);
  final AdminService _service;

  Future<void> approve(int id) => submit(() => _service.approve(id));
  Future<void> refuse(int id) => submit(() => _service.refuse(id));
}

class ReviewCubit extends MarketplaceCubit<List<Review>> {
  ReviewCubit(this._service, AuthCubit auth, this.productId)
    : super(() => _service.list(productId), auth: auth, allowGuestReads: true);
  final ReviewService _service;
  final int productId;

  Future<bool> isEligible() => _service.isEligible(productId);
  Future<void> add(int rating, {String? comment}) => submit(() async {
    await _service.add(productId, rating, comment: comment);
  });
}

typedef NotificationInbox = ({
  List<MarketplaceNotification> notifications,
  int unreadCount,
});

class NotificationCubit extends MarketplaceCubit<NotificationInbox> {
  NotificationCubit(this._service, AuthCubit auth, {bool unreadOnly = false})
    : super(
        () async => (
          notifications: await _service.list(unreadOnly: unreadOnly),
          unreadCount: await _service.unreadCount(),
        ),
        auth: auth,
      );
  final NotificationService _service;

  Future<void> markRead(int id) => submit(() => _service.markRead(id));
}
