import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'core/config/supabase_config.dart';
import 'data/service/auth_service.dart';
import 'data/service/reviewed_contract.dart';
import 'data/repository/account_repository.dart';
import 'presentation/marketplace/account_cubit.dart';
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
        child: BlocBuilder<AuthCubit, AuthViewState>(
          builder: (context, state) {
            final profile = state.profile;
            final verified =
                state.phase == SessionPhase.verified &&
                !state.requiresPasswordUpdate &&
                profile?.role != null &&
                profile?.id == state.user?.id;
            final contract = ReviewedContract.hosted(
              client,
              verified ? profile?.id : null,
            );
            final repository = AccountRepository(contract);
            return MultiRepositoryProvider(
              providers: [
                RepositoryProvider.value(value: contract),
                RepositoryProvider.value(value: repository),
                RepositoryProvider.value(value: contract.addresses),
                RepositoryProvider.value(value: contract.notifications),
                RepositoryProvider.value(value: contract.artisan),
                RepositoryProvider.value(value: contract.conversion),
              ],
              child: BlocProvider(
                key: ValueKey((
                  contract.account,
                  contract.enabled.isNotEmpty,
                  profile?.role,
                )),
                create: (_) =>
                    AccountCubit(repository, context.read<AuthCubit>()),
                child: GuestMarketplaceApp(
                  products: ProductService(publicClient),
                  boutiques: BoutiqueService(publicClient),
                  categories: CategoryService(publicClient),
                  reviews: ReviewService(publicClient),
                ),
              ),
            );
          },
        ),
      ),
    ),
  );
}
