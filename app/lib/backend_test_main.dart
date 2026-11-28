import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'core/config/supabase_config.dart';
import 'data/service/address_service.dart';
import 'data/service/admin_service.dart';
import 'data/service/artisan_service.dart';
import 'data/service/auth_service.dart';
import 'data/service/boutique_service.dart';
import 'data/service/cart_service.dart';
import 'data/service/category_service.dart';
import 'data/service/notification_service.dart';
import 'data/service/order_service.dart';
import 'data/service/product_service.dart';
import 'data/service/review_service.dart';
import 'domain/model/marketplace_failure.dart';
import 'domain/model/profile.dart';
import 'presentation/auth/auth_test_app.dart';
import 'presentation/auth/auth_cubit.dart';
import 'presentation/catalogue/catalogue_test_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Supabase.initialize(
    url: SupabaseConfig.url,
    publishableKey: SupabaseConfig.publishableKey,
    debug: false,
  );
  const redirect = String.fromEnvironment('SUPABASE_PASSWORD_RESET_REDIRECT');
  final client = Supabase.instance.client;
  final auth = AuthService(
    client,
    passwordResetRedirect: Uri.tryParse(redirect),
  );
  runApp(
    BlocProvider(
      create: (_) => AuthCubit(auth),
      child: AuthTestApp(
        catalogueBuilder: (_) => BackendTestScreen(client: client),
      ),
    ),
  );
}

/// Standalone smoke interface. Marketplace actions are read-only.
class BackendTestScreen extends StatefulWidget {
  const BackendTestScreen({super.key, required this.client});
  final SupabaseClient client;

  @override
  State<BackendTestScreen> createState() => _BackendTestScreenState();
}

class _BackendTestScreenState extends State<BackendTestScreen> {
  final _id = TextEditingController();
  final _password = TextEditingController();
  String? _result;
  bool _busy = false;
  int _generation = 0;

  @override
  void dispose() {
    _id.dispose();
    _password.dispose();
    super.dispose();
  }

  int get _requiredId {
    final id = int.tryParse(_id.text.trim());
    if (id == null || id <= 0) throw MarketplaceFailure.invalidInput;
    return id;
  }

  Future<void> _read(Future<String> Function() action) async {
    if (_busy) return;
    final generation = ++_generation;
    setState(() {
      _busy = true;
      _result = null;
    });
    String result;
    try {
      result = await action();
    } on MarketplaceFailure catch (failure) {
      result = failure.message;
    }
    if (!mounted || generation != _generation) return;
    setState(() {
      _busy = false;
      _result = result;
    });
  }

  Widget _button(String text, Future<String> Function() action) => TextButton(
    onPressed: _busy ? null : () => _read(action),
    child: Text(text),
  );

  @override
  Widget build(BuildContext context) => BlocConsumer<AuthCubit, AuthViewState>(
    listenWhen: (previous, next) => previous.user?.id != next.user?.id,
    listener: (_, _) => setState(() {
      _generation++;
      _busy = false;
      _result = null;
    }),
    builder: (context, state) {
      final client = widget.client;
      final role = state.profile?.role;
      final orders = OrderService(client);
      final artisan = ArtisanService(client);
      final admin = AdminService(client);
      return Scaffold(
        appBar: AppBar(title: const Text('Backend testing')),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            OutlinedButton(
              onPressed: () => Navigator.of(context).push<void>(
                MaterialPageRoute(
                  builder: (_) => CatalogueTestScreen(
                    products: ProductService(client),
                    boutiques: BoutiqueService(client),
                    categories: CategoryService(client),
                  ),
                ),
              ),
              child: const Text('Open catalogue'),
            ),
            Text(
              role?.name ??
                  (state.isAuthenticated ? 'Role unavailable' : 'Guest'),
            ),
            TextField(
              controller: _id,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Record ID for scoped checks',
              ),
            ),
            _button(
              'Product reviews',
              () async =>
                  '${(await ReviewService(client).list(_requiredId)).length} reviews',
            ),
            if (role == UserRole.client) ...[
              _button(
                'My addresses',
                () async =>
                    '${(await AddressService(client).list()).length} addresses',
              ),
              _button('My cart', () async {
                final cart = await CartService(client).getCart();
                return cart == null
                    ? 'No cart yet'
                    : '${cart.items.length} items';
              }),
              _button(
                'My orders',
                () async => '${(await orders.history()).length} orders',
              ),
              _button('Order details by ID', () async {
                final details = await orders.details(_requiredId);
                return details == null
                    ? 'Order unavailable'
                    : '${details.order.status.name}, ${details.items.length} items';
              }),
              _button(
                'Review eligibility',
                () async => await ReviewService(client).isEligible(_requiredId)
                    ? 'Eligible'
                    : 'Ineligible',
              ),
            ],
            if (role == UserRole.artisan) ...[
              _button(
                'My boutique',
                () async =>
                    (await artisan.boutique())?.status.name ?? 'No boutique',
              ),
              _button(
                'Products in boutique ID',
                () async =>
                    '${(await artisan.products(_requiredId)).length} products',
              ),
              _button(
                'Received orders for boutique ID',
                () async =>
                    '${(await orders.received(_requiredId)).length} orders',
              ),
              _button('Dashboard for boutique ID', () async {
                final dashboard = await artisan.dashboard(_requiredId);
                return '${dashboard.orderCount} orders, ${dashboard.lowStock.length} low-stock rows in page';
              }),
            ],
            if (role == UserRole.admin) ...[
              _button(
                'Pending boutiques',
                () async =>
                    '${(await admin.pendingBoutiques()).length} pending boutiques',
              ),
              _button(
                'Boutique details by ID',
                () async =>
                    (await admin.boutiqueDetails(_requiredId))?.status.name ??
                    'Boutique unavailable',
              ),
              _button(
                'Product supervision',
                () async =>
                    '${(await admin.products()).length} products in page',
              ),
              _button(
                'Order supervision',
                () async =>
                    '${(await orders.supervise()).length} orders in page',
              ),
            ],
            if (state.isAuthenticated)
              _button(
                'Unread notifications',
                () async =>
                    '${await NotificationService(client).unreadCount()} unread',
              ),
            if (state.requiresPasswordUpdate) ...[
              TextField(
                controller: _password,
                obscureText: true,
                decoration: const InputDecoration(labelText: 'New password'),
              ),
              TextButton(
                onPressed: state.isSubmitting
                    ? null
                    : () async {
                        final password = _password.text;
                        _password.clear();
                        await context.read<AuthCubit>().updatePassword(
                          password: password,
                        );
                      },
                child: const Text('Update recovery password'),
              ),
              if (state.failure case final failure?) Text(failure.message),
            ],
            if (_busy) const LinearProgressIndicator(),
            if (_result case final result?) Text(result),
          ],
        ),
      );
    },
  );
}
