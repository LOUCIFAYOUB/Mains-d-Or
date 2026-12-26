import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../data/service/boutique_service.dart';
import '../../data/service/category_service.dart';
import '../../data/service/product_service.dart';
import '../../data/service/review_service.dart';
import '../auth/auth_cubit.dart';
import '../auth/auth_test_app.dart';
import 'catalogue_test_screen.dart';

/// Guest-first backend preview. The production router can bind the same services.
class GuestMarketplaceApp extends StatelessWidget {
  const GuestMarketplaceApp({
    super.key,
    required this.products,
    required this.boutiques,
    required this.categories,
    required this.reviews,
  });

  final ProductService products;
  final BoutiqueService boutiques;
  final CategoryService categories;
  final ReviewService reviews;

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: "Main d'Or",
    debugShowCheckedModeBanner: false,
    home: CatalogueTestScreen(
      products: products,
      boutiques: boutiques,
      categories: categories,
      reviews: reviews,
      accountAction: Builder(
        builder: (context) => TextButton(
          onPressed: () => Navigator.of(context).push<void>(
            MaterialPageRoute(
              builder: (_) => BlocListener<AuthCubit, AuthViewState>(
                listenWhen: (previous, next) =>
                    previous.isAuthenticated && !next.isAuthenticated,
                listener: (context, _) => Navigator.of(context).pop(),
                child: const AuthTestScreen(),
              ),
            ),
          ),
          child: Text(
            context.watch<AuthCubit>().state.isAuthenticated
                ? 'Account'
                : 'Sign in',
          ),
        ),
      ),
    ),
  );
}
