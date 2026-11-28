import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'core/config/supabase_config.dart';
import 'data/service/auth_service.dart';
import 'data/service/boutique_service.dart';
import 'data/service/category_service.dart';
import 'data/service/product_service.dart';
import 'presentation/auth/auth_cubit.dart';
import 'presentation/auth/auth_test_app.dart';
import 'presentation/catalogue/catalogue_test_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Supabase.initialize(
    url: SupabaseConfig.url,
    publishableKey: SupabaseConfig.publishableKey,
    debug: false,
  );

  const resetRedirect = String.fromEnvironment(
    'SUPABASE_PASSWORD_RESET_REDIRECT',
  );
  final client = Supabase.instance.client;
  final auth = AuthService(
    client,
    passwordResetRedirect: Uri.tryParse(resetRedirect),
  );
  runApp(
    BlocProvider(
      create: (_) => AuthCubit(auth),
      child: AuthTestApp(
        catalogueBuilder: (_) => CatalogueTestScreen(
          products: ProductService(client),
          boutiques: BoutiqueService(client),
          categories: CategoryService(client),
        ),
      ),
    ),
  );
}
