import 'package:flutter/material.dart';

import '../../data/service/image_service.dart';
import '../../domain/model/marketplace_images.dart';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../data/service/boutique_service.dart';
import '../../data/service/category_service.dart';
import '../../data/service/product_service.dart';
import '../../data/service/review_service.dart';
import '../../domain/model/boutique.dart';
import '../../domain/model/catalogue_query.dart';
import '../../domain/model/category.dart';
import '../../domain/model/product.dart';
import '../../domain/model/review.dart';
import 'catalogue_cubit.dart';

class CatalogueTestScreen extends StatelessWidget {
  const CatalogueTestScreen({
    super.key,
    required this.products,
    required this.boutiques,
    required this.categories,
    this.reviews,
    this.accountAction,
  });

  final ProductService products;
  final BoutiqueService boutiques;
  final CategoryService categories;
  final ReviewService? reviews;
  final Widget? accountAction;

  // Small pages make pagination easier to check with the existing test data.
  static const _productTestPageSize = 2;
  static const _testPageSize = 5;

  @override
  Widget build(BuildContext context) => DefaultTabController(
    length: 3,
    child: Scaffold(
      appBar: AppBar(
        title: const Text('Test Catalogue'),
        actions: [?accountAction],
        bottom: const TabBar(
          tabs: [
            Tab(text: 'Products'),
            Tab(text: 'Boutiques'),
            Tab(text: 'Categories'),
          ],
        ),
      ),
      body: TabBarView(
        children: [
          BlocProvider(
            create: (_) =>
                ProductCatalogueCubit(products, pageSize: _productTestPageSize)
                  ..load(),
            child: _ProductTab(
              categories: categories,
              onProduct: (product) => _openProduct(context, product.id),
            ),
          ),
          BlocProvider(
            create: (_) =>
                BoutiqueCatalogueCubit(boutiques, pageSize: _testPageSize)
                  ..load(),
            child: _BoutiqueTab(
              onBoutique: (boutique) => _openBoutique(context, boutique.id),
            ),
          ),
          _CatalogueRead<List<Category>>(
            load: categories.getCategories,
            builder: (context, categories) {
              if (categories.isEmpty) {
                return const Center(child: Text('No categories found.'));
              }
              return ListView(
                children: [
                  for (final category in categories)
                    ListTile(
                      title: Text(category.name),
                      subtitle: category.description == null
                          ? null
                          : Text(category.description!),
                    ),
                ],
              );
            },
          ),
        ],
      ),
    ),
  );

  void _openProduct(BuildContext context, int id) {
    Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => Scaffold(
          appBar: AppBar(title: const Text('Product details')),
          body: _CatalogueRead<ProductDetails?>(
            load: () => products.getProductById(id),
            builder: (context, details) {
              if (details == null) {
                return const Center(child: Text('Product unavailable.'));
              }
              final product = details.product;
              return ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  CatalogueImage(url: product.imageUrl, size: 180),
                  Text(
                    product.name,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  if (product.description case final description?)
                    Text(description),
                  Text('Price: ${product.price}'),
                  Text('Stock: ${product.stock}'),
                  if (reviews case final service?)
                    _CatalogueRead<List<Review>>(
                      load: () => service.list(product.id),
                      builder: (_, rows) => Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Reviews'),
                          if (rows.isEmpty) const Text('No reviews yet.'),
                          for (final review in rows)
                            ListTile(
                              title: Text('${review.rating} / 5'),
                              subtitle: review.comment == null
                                  ? null
                                  : Text(review.comment!),
                            ),
                        ],
                      ),
                    ),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(details.boutique.name),
                    subtitle: Text(details.boutique.city),
                    onTap: () => _openBoutique(context, details.boutique.id),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  void _openBoutique(BuildContext context, int id) {
    Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => Scaffold(
          appBar: AppBar(title: const Text('Boutique details')),
          body: _CatalogueRead<Boutique?>(
            load: () => boutiques.getBoutiqueById(id),
            builder: (context, boutique) {
              if (boutique == null) {
                return const Center(child: Text('Boutique unavailable.'));
              }
              return BlocProvider(
                create: (_) => ProductCatalogueCubit(
                  products,
                  query: ProductQuery(boutiqueId: id),
                  pageSize: _testPageSize,
                )..load(),
                child: Column(
                  children: [
                    ListTile(
                      leading: CatalogueImage(
                        url: boutique.logoUrl,
                        kind: ImageTargetKind.boutiqueLogo,
                      ),
                      title: Text(boutique.name),
                      subtitle: Text(boutique.city),
                    ),
                    if (boutique.description case final description?)
                      Padding(
                        padding: const EdgeInsets.all(8),
                        child: Text(description),
                      ),
                    const Divider(),
                    Expanded(
                      child: _PagedList<Product, ProductCatalogueCubit>(
                        tile: (_, product) => _ProductTile(
                          product: product,
                          onTap: () => _openProduct(context, product.id),
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _ProductTab extends StatefulWidget {
  const _ProductTab({required this.categories, required this.onProduct});

  final CategoryService categories;
  final ValueChanged<Product> onProduct;

  @override
  State<_ProductTab> createState() => _ProductTabState();
}

class _ProductTabState extends State<_ProductTab> {
  final _form = GlobalKey<FormState>();
  final _keyword = TextEditingController();
  final _city = TextEditingController();
  final _min = TextEditingController();
  final _max = TextEditingController();
  int? _categoryId;

  @override
  void dispose() {
    _keyword.dispose();
    _city.dispose();
    _min.dispose();
    _max.dispose();
    super.dispose();
  }

  void _apply() {
    if (!_form.currentState!.validate()) return;
    context.read<ProductCatalogueCubit>().setQuery(
      ProductQuery(
        keyword: _keyword.text,
        categoryId: _categoryId,
        city: _city.text,
        minPrice: num.tryParse(_min.text.trim()),
        maxPrice: num.tryParse(_max.text.trim()),
      ),
    );
  }

  String? _priceError(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return null;
    final price = num.tryParse(text);
    return price != null && price.isFinite && price >= 0
        ? null
        : 'Enter a non-negative number.';
  }

  @override
  Widget build(BuildContext context) =>
      _PagedList<Product, ProductCatalogueCubit>(
        header: Form(
          key: _form,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              children: [
                TextField(
                  controller: _keyword,
                  onSubmitted: (_) => _apply(),
                  decoration: const InputDecoration(labelText: 'Product name'),
                ),
                _CatalogueRead<List<Category>>(
                  load: widget.categories.getCategories,
                  builder: (context, categories) => DropdownButton<int>(
                    isExpanded: true,
                    value: _categoryId,
                    items: [
                      const DropdownMenuItem<int>(
                        value: null,
                        child: Text('All categories'),
                      ),
                      for (final category in categories)
                        DropdownMenuItem(
                          value: category.id,
                          child: Text(category.name),
                        ),
                    ],
                    onChanged: (id) => setState(() => _categoryId = id),
                  ),
                ),
                TextField(
                  controller: _city,
                  decoration: const InputDecoration(labelText: 'Boutique city'),
                ),
                Row(
                  children: [
                    Expanded(child: _priceField(_min, 'Minimum price')),
                    const SizedBox(width: 12),
                    Expanded(child: _priceField(_max, 'Maximum price')),
                  ],
                ),
                TextButton(
                  onPressed: _apply,
                  child: const Text('Apply search and filters'),
                ),
              ],
            ),
          ),
        ),
        tile: (_, product) => _ProductTile(
          product: product,
          onTap: () => widget.onProduct(product),
        ),
      );

  Widget _priceField(TextEditingController controller, String label) =>
      TextFormField(
        controller: controller,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        decoration: InputDecoration(labelText: label),
        validator: _priceError,
      );
}

class _BoutiqueTab extends StatelessWidget {
  const _BoutiqueTab({required this.onBoutique});

  final ValueChanged<Boutique> onBoutique;

  @override
  Widget build(BuildContext context) =>
      _PagedList<Boutique, BoutiqueCatalogueCubit>(
        header: Padding(
          padding: const EdgeInsets.all(12),
          child: TextField(
            decoration: const InputDecoration(
              labelText: 'Boutique name',
              helperText: 'Press Enter to search',
            ),
            textInputAction: TextInputAction.search,
            onSubmitted: context.read<BoutiqueCatalogueCubit>().setQuery,
          ),
        ),
        tile: (_, boutique) => ListTile(
          leading: CatalogueImage(
            url: boutique.logoUrl,
            kind: ImageTargetKind.boutiqueLogo,
          ),
          title: Text(boutique.name),
          subtitle: Text(boutique.city),
          onTap: () => onBoutique(boutique),
        ),
      );
}

class _ProductTile extends StatelessWidget {
  const _ProductTile({required this.product, required this.onTap});

  final Product product;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => ListTile(
    leading: CatalogueImage(url: product.imageUrl),
    title: Text(product.name),
    subtitle: Text('Price: ${product.price}'),
    onTap: onTap,
  );
}

class _PagedList<T, C extends CatalogueCubit<T, Object>>
    extends StatelessWidget {
  const _PagedList({this.header, required this.tile});

  final Widget? header;
  final Widget Function(BuildContext, T) tile;

  @override
  Widget build(BuildContext context) => BlocBuilder<C, CatalogueState<T>>(
    builder: (context, state) {
      final cubit = context.read<C>();
      final failure = state.failure;
      return CustomScrollView(
        slivers: [
          if (header case final widget?) SliverToBoxAdapter(child: widget),
          if (state.status == CatalogueStatus.loading)
            const SliverToBoxAdapter(
              child: Center(child: CircularProgressIndicator()),
            ),
          if (state.status == CatalogueStatus.empty)
            const SliverToBoxAdapter(
              child: Center(child: Text('No results found.')),
            ),
          SliverList.builder(
            itemCount: state.items.length,
            itemBuilder: (context, index) => tile(context, state.items[index]),
          ),
          if (state.isLoadingMore)
            const SliverToBoxAdapter(
              child: Center(child: CircularProgressIndicator()),
            )
          else if (failure != null)
            SliverToBoxAdapter(
              child: _ReadError(message: failure.message, retry: cubit.retry),
            )
          else if (state.hasMore)
            SliverToBoxAdapter(
              child: TextButton(
                onPressed: cubit.loadMore,
                child: const Text('Load more'),
              ),
            ),
        ],
      );
    },
  );
}

class _CatalogueRead<T> extends StatefulWidget {
  const _CatalogueRead({required this.load, required this.builder});

  final Future<T> Function() load;
  final Widget Function(BuildContext, T) builder;

  @override
  State<_CatalogueRead<T>> createState() => _CatalogueReadState<T>();
}

class _CatalogueReadState<T> extends State<_CatalogueRead<T>> {
  late Future<T> _future = widget.load();

  @override
  Widget build(BuildContext context) => FutureBuilder<T>(
    future: _future,
    builder: (context, snapshot) {
      if (snapshot.connectionState != ConnectionState.done) {
        return const Center(child: CircularProgressIndicator());
      }
      if (snapshot.hasError) {
        return _ReadError(
          message: CatalogueFailure.unavailable.message,
          retry: () => setState(() => _future = widget.load()),
        );
      }
      return widget.builder(context, snapshot.data as T);
    },
  );
}

class _ReadError extends StatelessWidget {
  const _ReadError({required this.message, required this.retry});

  final String message;
  final VoidCallback retry;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Text(message),
      TextButton(onPressed: retry, child: const Text('Retry')),
    ],
  );
}

class CatalogueImage extends StatefulWidget {
  const CatalogueImage({
    super.key,
    required this.url,
    this.size = 40,
    this.kind = ImageTargetKind.product,
  });
  final String? url;
  final double size;
  final ImageTargetKind kind;
  @override
  State<CatalogueImage> createState() => _CatalogueImageState();
}

class _CatalogueImageState extends State<CatalogueImage> {
  Future<Uri?>? _signed;
  bool retried = false;
  @override
  void didUpdateWidget(CatalogueImage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.url != widget.url || oldWidget.kind != widget.kind) {
      _signed = null;
      retried = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final path = widget.url ?? '';
    final uri = Uri.tryParse(path);
    final fallback = SizedBox.square(
      dimension: widget.size,
      child: const Icon(Icons.image_outlined),
    );
    final service = context.read<ImageService?>();
    Widget show(Uri? value, {bool signed = false}) {
      if (value == null ||
          value.scheme != 'https' ||
          value.host.isEmpty ||
          value.userInfo.isNotEmpty) {
        return fallback;
      }
      return Image.network(
        value.toString(),
        width: widget.size,
        height: widget.size,
        fit: BoxFit.contain,
        errorBuilder: (_, _, _) {
          if (signed && !retried && service != null) {
            retried = true;
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (mounted && widget.url == path) {
                setState(() {
                  _signed = service.resolve(widget.kind, path, force: true);
                });
              }
            });
          }
          return SizedBox.square(
            dimension: widget.size,
            child: const Icon(Icons.broken_image_outlined),
          );
        },
      );
    }

    if (path.isEmpty || uri == null || uri.hasScheme || service == null) {
      return show(uri);
    }
    return FutureBuilder<Uri?>(
      future: _signed ??= service.resolve(widget.kind, path),
      builder: (_, snapshot) => show(
        snapshot.connectionState == ConnectionState.done ? snapshot.data : null,
        signed: true,
      ),
    );
  }
}
