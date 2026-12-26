import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'core/config/supabase_config.dart';
import 'data/service/auth_service.dart';
import 'data/service/image_service.dart';
import 'data/service/boutique_service.dart';
import 'data/service/category_service.dart';
import 'data/service/product_service.dart';
import 'data/service/public_catalogue_client.dart';
import 'data/service/review_service.dart';
import 'presentation/auth/auth_cubit.dart';
import 'presentation/catalogue/guest_marketplace_app.dart';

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
  final publicClient = createPublicCatalogueClient(
    SupabaseConfig.url,
    SupabaseConfig.publishableKey,
  );
  final auth = AuthService(
    client,
    passwordResetRedirect: Uri.tryParse(resetRedirect),
  );
  runApp(
    RepositoryProvider.value(
      value: ImageService.public(publicClient),
      child: BlocProvider(
        create: (_) => AuthCubit(auth),
        child: GuestMarketplaceApp(
          products: ProductService(publicClient),
          boutiques: BoutiqueService(publicClient),
          categories: CategoryService(publicClient),
          reviews: ReviewService(publicClient),
        ),
      ),
    ),
  );
}
