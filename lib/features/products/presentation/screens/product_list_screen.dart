import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../app/router/app_router.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/app_empty_widget.dart';
import '../../../../core/widgets/app_error_widget.dart';
import '../../domain/entities/product.dart';
import '../providers/product_providers.dart';
import '../widgets/category_filter.dart';
import '../widgets/floating_nav_bar.dart';
import '../widgets/product_grid.dart';
import '../widgets/product_search_bar.dart';
import 'profile_screen.dart';

class ProductListScreen extends ConsumerStatefulWidget {
  const ProductListScreen({super.key});

  @override
  ConsumerState<ProductListScreen> createState() => _ProductListScreenState();
}

class _ProductListScreenState extends ConsumerState<ProductListScreen> {
  late final ScrollController _scrollController;
  late final TextEditingController _searchController;
  late final FocusNode _searchFocusNode;

  @override
  void initState() {
    super.initState();
    _scrollController = ScrollController()..addListener(_onScroll);
    _searchController = TextEditingController();
    _searchFocusNode = FocusNode();
  }

  @override
  void dispose() {
    _scrollController
      ..removeListener(_onScroll)
      ..dispose();
    _searchController.dispose();
    _searchFocusNode.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    final position = _scrollController.position;
    if (position.pixels >= position.maxScrollExtent - 320) {
      ref.read(productListProvider.notifier).loadMore();
    }
  }

  void _showSortBottomSheet(ProductSortOption currentSort) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppRadius.xl),
        ),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.xl,
                    vertical: AppSpacing.sm,
                  ),
                  child: Text(
                    'Sort Products',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                const Divider(),
                ...ProductSortOption.values.map((option) {
                  final selected = option == currentSort;
                  return ListTile(
                    title: Text(
                      option.label,
                      style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                            fontWeight:
                                selected ? FontWeight.w600 : FontWeight.w400,
                            color: selected
                                ? AppColors.primary
                                : AppColors.textPrimary,
                          ),
                    ),
                    trailing: selected
                        ? const Icon(
                            Icons.check_rounded,
                            color: AppColors.primary,
                          )
                        : null,
                    onTap: () {
                      Navigator.of(sheetContext).pop();
                      ref
                          .read(productListProvider.notifier)
                          .setSortOption(option);
                    },
                  );
                }),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showNotificationsSheet(List<Product> products) {
    final deals = [...products]
      ..sort((a, b) => b.discountPercentage.compareTo(a.discountPercentage));
    final topDeals = deals.take(4).toList();

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppRadius.xl),
        ),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Top Deals from Catalog',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const Divider(height: AppSpacing.lg),
                if (topDeals.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: AppSpacing.lg),
                    child: Text('No active deals loaded yet.'),
                  )
                else
                  ...topDeals.map(
                    (product) => ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          color: AppColors.lavenderSurface,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          '-${product.discountPercentage.round()}%',
                          style:
                              Theme.of(context).textTheme.labelSmall?.copyWith(
                                    color: AppColors.primary,
                                    fontWeight: FontWeight.w800,
                                  ),
                        ),
                      ),
                      title: Text(
                        product.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      subtitle: Text(
                        '${Formatters.formatCategoryName(product.category)} • ${Formatters.formatPrice(product.price)}',
                      ),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () {
                        Navigator.of(sheetContext).pop();
                        context.push('/products/${product.id}');
                      },
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final productsAsync = ref.watch(productListProvider);
    final categoriesAsync = ref.watch(categoriesProvider);
    final cartCount = ref.watch(cartTotalCountProvider);
    final savedProducts = ref.watch(savedProductsProvider);
    final navIndex = ref.watch(activeNavTabProvider);
    final currentState = productsAsync.valueOrNull;
    final currentSort =
        currentState?.sortOption ?? ProductSortOption.defaultSort;
    final selectedCategory = currentState?.selectedCategory;
    final isSearching = (currentState?.searchQuery ?? '').trim().isNotEmpty;

    return Scaffold(
      backgroundColor: AppColors.background,
      extendBody: true,
      body: navIndex == 3
          ? _SavedProductsView(
              products: savedProducts.values.toList(),
              onProductTap: (p) => context.push('/products/${p.id}'),
              onBrowseTap: () =>
                  ref.read(activeNavTabProvider.notifier).state = 0,
            )
          : navIndex == 4
              ? ProfileScreen(
                  onOpenBag: () => context.push(AppRoutes.cart),
                  onOpenSaved: () =>
                      ref.read(activeNavTabProvider.notifier).state = 3,
                  onOpenCategories: () => context.push(AppRoutes.categories),
                  onOpenDeals: () => _showNotificationsSheet(
                    currentState?.products ?? const [],
                  ),
                  onRefreshStorefront: () {
                    ref.read(activeNavTabProvider.notifier).state = 0;
                    ref.invalidate(categoriesProvider);
                    ref.read(productListProvider.notifier).refresh();
                  },
                )
              : Column(
                  children: [
                    _HeroHeader(
                      searchController: _searchController,
                      searchFocusNode: _searchFocusNode,
                      isSearching: productsAsync.isLoading,
                      cartCount: cartCount,
                      currentSort: currentSort,
                      categories: categoriesAsync.valueOrNull ?? const [],
                      categoriesLoading: categoriesAsync.isLoading,
                      selectedCategory: selectedCategory,
                      onSearchChanged: (value) => ref
                          .read(productListProvider.notifier)
                          .updateSearchQuery(value),
                      onClearSearch: () {
                        _searchController.clear();
                        ref.read(productListProvider.notifier).clearSearch();
                      },
                      onSortTap: () => _showSortBottomSheet(currentSort),
                      onNotificationsTap: () => _showNotificationsSheet(
                        currentState?.products ?? const [],
                      ),
                      onCartTap: () => context.push(AppRoutes.cart),
                      onCategorySelected: (slug) {
                        _searchController.clear();
                        ref
                            .read(productListProvider.notifier)
                            .selectCategory(slug);
                      },
                    ),
                    if (currentState?.isFromCache ?? false)
                      _OfflineBanner(
                        onRefresh: () =>
                            ref.read(productListProvider.notifier).refresh(),
                      ),
                    Expanded(
                      child: productsAsync.when(
                        loading: () => const ProductGridSkeleton(),
                        error: (error, _) {
                          final message = error is Failure
                              ? error.message
                              : 'Something went wrong while loading products.';
                          return AppErrorWidget(
                            title: error is NetworkFailure
                                ? 'You’re offline'
                                : 'Unable to load products',
                            message: message,
                            icon: error is NetworkFailure
                                ? Icons.wifi_off_rounded
                                : Icons.error_outline_rounded,
                            onRetry: () {
                              ref.invalidate(categoriesProvider);
                              ref.read(productListProvider.notifier).refresh();
                            },
                          );
                        },
                        data: (data) {
                          if (data.products.isEmpty) {
                            return _buildEmptyState(data);
                          }

                          return RefreshIndicator(
                            color: AppColors.primary,
                            onRefresh: () => ref
                                .read(productListProvider.notifier)
                                .refresh(),
                            child: CustomScrollView(
                              controller: _scrollController,
                              physics: const AlwaysScrollableScrollPhysics(),
                              slivers: [
                                if (!isSearching && selectedCategory == null)
                                  SliverToBoxAdapter(
                                    child: _PromoBannerCarousel(
                                      featuredProducts: data.products,
                                      onBannerTap: () {
                                        final firstCategory = (categoriesAsync
                                                    .valueOrNull ??
                                                const [])
                                            .firstOrNull
                                            ?.slug;
                                        if (firstCategory != null) {
                                          ref
                                              .read(
                                                productListProvider.notifier,
                                              )
                                              .selectCategory(firstCategory);
                                        }
                                      },
                                      onProductTap: (product) => context
                                          .push('/products/${product.id}'),
                                    ),
                                  ),
                                SliverToBoxAdapter(
                                  child: _ResultsHeader(
                                    sortOption: data.sortOption,
                                    selectedCategory: data.selectedCategory,
                                    searchQuery: data.searchQuery,
                                    onSortTap: () =>
                                        _showSortBottomSheet(data.sortOption),
                                  ),
                                ),
                                ProductGrid(
                                  products: data.products,
                                  hasMore: data.hasMore,
                                  isLoadingMore: data.isLoadingMore,
                                  paginationError: data.paginationError,
                                  onRetryLoadMore: () => ref
                                      .read(productListProvider.notifier)
                                      .loadMore(),
                                  onProductTap: (product) {
                                    context.push('/products/${product.id}');
                                  },
                                ),
                                const SliverToBoxAdapter(
                                  child: SizedBox(height: 88),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
      bottomNavigationBar: FloatingNavBar(
        selectedIndex: navIndex,
        savedCount: savedProducts.length,
        onHomeTap: () {
          if (navIndex == 0 && _scrollController.hasClients) {
            _scrollController.animateTo(
              0,
              duration: const Duration(milliseconds: 250),
              curve: Curves.easeOut,
            );
          }
          ref.read(activeNavTabProvider.notifier).state = 0;
        },
        onCategoriesTap: () => context.push(AppRoutes.categories),
        onSearchTap: () {
          ref.read(activeNavTabProvider.notifier).state = 0;
          if (_scrollController.hasClients) {
            _scrollController.animateTo(
              0,
              duration: const Duration(milliseconds: 250),
              curve: Curves.easeOut,
            );
          }
          _searchFocusNode.requestFocus();
        },
        onSavedTap: () => ref.read(activeNavTabProvider.notifier).state = 3,
        onProfileTap: () => ref.read(activeNavTabProvider.notifier).state = 4,
      ),
    );
  }

  Widget _buildEmptyState(ProductListState data) {
    if (data.searchQuery.trim().isNotEmpty) {
      return AppEmptyWidget(
        icon: Icons.search_off_rounded,
        title: 'No matching products',
        message:
            'We couldn’t find any products matching “${data.searchQuery.trim()}”.',
        actionLabel: 'Clear Search',
        onAction: () {
          _searchController.clear();
          ref.read(productListProvider.notifier).clearSearch();
        },
      );
    }

    if (data.selectedCategory != null) {
      return AppEmptyWidget(
        icon: Icons.category_outlined,
        title: 'No products in this category',
        message: 'Try exploring other categories or view all products.',
        actionLabel: 'Show All Products',
        onAction: () {
          ref.read(productListProvider.notifier).selectCategory(null);
        },
      );
    }

    return AppEmptyWidget(
      title: 'No products available',
      message: 'Pull down or tap refresh to check for new products.',
      actionLabel: 'Refresh',
      onAction: () => ref.read(productListProvider.notifier).refresh(),
    );
  }
}

class _HeroHeader extends StatelessWidget {
  const _HeroHeader({
    required this.searchController,
    required this.searchFocusNode,
    required this.isSearching,
    required this.cartCount,
    required this.currentSort,
    required this.categories,
    required this.categoriesLoading,
    required this.selectedCategory,
    required this.onSearchChanged,
    required this.onClearSearch,
    required this.onSortTap,
    required this.onNotificationsTap,
    required this.onCartTap,
    required this.onCategorySelected,
  });

  final TextEditingController searchController;
  final FocusNode searchFocusNode;
  final bool isSearching;
  final int cartCount;
  final ProductSortOption currentSort;
  final List<ProductCategory> categories;
  final bool categoriesLoading;
  final String? selectedCategory;
  final ValueChanged<String> onSearchChanged;
  final VoidCallback onClearSearch;
  final VoidCallback onSortTap;
  final VoidCallback onNotificationsTap;
  final VoidCallback onCartTap;
  final ValueChanged<String?> onCategorySelected;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Positioned.fill(
          child: Container(
            color: const Color(0xFF140B34),
            child: Image.asset(
              'assets/images/header_bg.jpg',
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => const SizedBox.shrink(),
            ),
          ),
        ),
        Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                stops: const [0.0, 0.58, 1.0],
                colors: [
                  const Color(0xFF0E0826).withValues(alpha: 0.35),
                  const Color(0xFF140B34).withValues(alpha: 0.15),
                  AppColors.background,
                ],
              ),
            ),
          ),
        ),
        SafeArea(
          bottom: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  AppSpacing.md,
                  AppSpacing.lg,
                  AppSpacing.md,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Flexible(
                                    child: RichText(
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      text: TextSpan(
                                        style: Theme.of(context)
                                            .textTheme
                                            .headlineSmall
                                            ?.copyWith(
                                              fontWeight: FontWeight.w800,
                                              color: Colors.white,
                                            ),
                                        children: const [
                                          TextSpan(text: 'Product '),
                                          TextSpan(
                                            text: 'Explorer',
                                            style: TextStyle(
                                              color: Color(0xFFC084FC),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 4),
                                  const Icon(
                                    Icons.auto_awesome,
                                    size: 16,
                                    color: Color(0xFFFBBF24),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'Discover and explore amazing products',
                                style: Theme.of(context)
                                    .textTheme
                                    .bodySmall
                                    ?.copyWith(
                                      color: Colors.white.withValues(alpha: 0.85),
                                    ),
                              ),
                            ],
                          ),
                        ),
                        _GlassIconButton(
                          onTap: onNotificationsTap,
                          child: const Badge(
                            smallSize: 8,
                            backgroundColor: AppColors.error,
                            child: Icon(
                              Icons.notifications_none_rounded,
                              color: Colors.white,
                              size: 20,
                            ),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        _GlassIconButton(
                          onTap: onCartTap,
                          child: Badge(
                            isLabelVisible: cartCount > 0,
                            label: Text('$cartCount'),
                            backgroundColor: AppColors.error,
                            child: const Icon(
                              Icons.shopping_bag_outlined,
                              color: Colors.white,
                              size: 20,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Row(
                      children: [
                        Expanded(
                          child: ProductSearchBar(
                            controller: searchController,
                            focusNode: searchFocusNode,
                            isSearching: isSearching,
                            onChanged: onSearchChanged,
                            onClear: onClearSearch,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Material(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(14),
                          child: InkWell(
                            onTap: onSortTap,
                            borderRadius: BorderRadius.circular(14),
                            child: Container(
                              width: 46,
                              height: 46,
                              alignment: Alignment.center,
                              child: Icon(
                                Icons.tune_rounded,
                                color: currentSort !=
                                        ProductSortOption.defaultSort
                                    ? AppColors.primary
                                    : AppColors.textPrimary,
                                size: 20,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                child: CategoryFilter(
                  categories: categories,
                  selectedCategory: selectedCategory,
                  isLoading: categoriesLoading,
                  onSelected: onCategorySelected,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _GlassIconButton extends StatelessWidget {
  const _GlassIconButton({
    required this.onTap,
    required this.child,
  });

  final VoidCallback onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.black.withValues(alpha: 0.28),
      shape: const CircleBorder(),
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.22),
            ),
          ),
          alignment: Alignment.center,
          child: child,
        ),
      ),
    );
  }
}

class _PromoBannerCarousel extends StatefulWidget {
  const _PromoBannerCarousel({
    required this.featuredProducts,
    required this.onBannerTap,
    required this.onProductTap,
  });

  final List<Product> featuredProducts;
  final VoidCallback onBannerTap;
  final ValueChanged<Product> onProductTap;

  @override
  State<_PromoBannerCarousel> createState() => _PromoBannerCarouselState();
}

class _PromoBannerCarouselState extends State<_PromoBannerCarousel> {
  final PageController _controller = PageController();
  int _page = 0;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final sortedByDiscount = [...widget.featuredProducts]
      ..sort((a, b) => b.discountPercentage.compareTo(a.discountPercentage));
    final highlightProducts = sortedByDiscount.take(2).toList();
    final slideCount = 1 + highlightProducts.length;

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.xs,
        AppSpacing.lg,
        AppSpacing.sm,
      ),
      child: SizedBox(
        height: 164,
        child: Stack(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: PageView(
                controller: _controller,
                onPageChanged: (index) => setState(() => _page = index),
                children: [
                  GestureDetector(
                    onTap: widget.onBannerTap,
                    child: Image.asset(
                      'assets/images/promo_banner.jpg',
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => Container(
                        decoration: const BoxDecoration(
                          gradient: AppColors.categoryActiveGradient,
                        ),
                      ),
                    ),
                  ),
                  ...highlightProducts.map((product) {
                    return GestureDetector(
                      onTap: () => widget.onProductTap(product),
                      child: Container(
                        decoration: const BoxDecoration(
                          gradient: LinearGradient(
                            colors: [Color(0xFF1E1B4B), Color(0xFF6D28D9)],
                          ),
                        ),
                        padding: const EdgeInsets.all(AppSpacing.xl),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.error,
                                borderRadius:
                                    BorderRadius.circular(AppRadius.pill),
                              ),
                              child: Text(
                                product.discountPercentage >= 1
                                    ? Formatters.formatDiscountOff(
                                        product.discountPercentage,
                                      )
                                    : Formatters.formatCategoryName(
                                        product.category,
                                      ),
                                style: Theme.of(context)
                                    .textTheme
                                    .labelSmall
                                    ?.copyWith(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w700,
                                    ),
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              product.title,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context)
                                  .textTheme
                                  .titleLarge
                                  ?.copyWith(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w800,
                                  ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${Formatters.formatPrice(product.price)} • Tap to explore',
                              style: Theme.of(context)
                                  .textTheme
                                  .bodySmall
                                  ?.copyWith(color: Colors.white70),
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
                ],
              ),
            ),
            if (slideCount > 1)
              Positioned(
                bottom: 10,
                left: 0,
                right: 0,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(slideCount, (index) {
                    final active = index == _page;
                    return AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      margin: const EdgeInsets.symmetric(horizontal: 3),
                      width: active ? 16 : 6,
                      height: 6,
                      decoration: BoxDecoration(
                        color: active
                            ? Colors.white
                            : Colors.white.withValues(alpha: 0.45),
                        borderRadius: BorderRadius.circular(AppRadius.pill),
                      ),
                    );
                  }),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _SavedProductsView extends StatelessWidget {
  const _SavedProductsView({
    required this.products,
    required this.onProductTap,
    required this.onBrowseTap,
  });

  final List<Product> products;
  final ValueChanged<Product> onProductTap;
  final VoidCallback onBrowseTap;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _CompactPurpleHeader(
          title: 'Saved Products',
          subtitle: '${products.length} ${products.length == 1 ? 'item' : 'items'} in your wishlist',
        ),
        Expanded(
          child: products.isEmpty
              ? AppEmptyWidget(
                  icon: Icons.favorite_border_rounded,
                  title: 'No saved products yet',
                  message:
                      'Tap the heart icon on any product to save it for later.',
                  actionLabel: 'Explore Products',
                  onAction: onBrowseTap,
                )
              : CustomScrollView(
                  slivers: [
                    ProductGrid(
                      products: products,
                      hasMore: false,
                      isLoadingMore: false,
                      onProductTap: onProductTap,
                    ),
                    const SliverToBoxAdapter(child: SizedBox(height: 92)),
                  ],
                ),
        ),
      ],
    );
  }
}

class _CompactPurpleHeader extends StatelessWidget {
  const _CompactPurpleHeader({
    required this.title,
    required this.subtitle,
  });

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: Stack(
        children: [
          Positioned.fill(
            child: Container(
              color: const Color(0xFF140B34),
              child: Image.asset(
                'assets/images/header_bg.jpg',
                fit: BoxFit.cover,
                width: double.infinity,
                errorBuilder: (_, _, _) => const SizedBox.shrink(),
              ),
            ),
          ),
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    const Color(0xFF0E0826).withValues(alpha: 0.35),
                    const Color(0xFF140B34).withValues(alpha: 0.72),
                  ],
                ),
              ),
            ),
          ),
          SafeArea(
            bottom: false,
            child: SizedBox(
              width: double.infinity,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  AppSpacing.lg,
                  AppSpacing.lg,
                  AppSpacing.lg,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                          ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: Colors.white70,
                          ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ResultsHeader extends StatelessWidget {
  const _ResultsHeader({
    required this.sortOption,
    required this.onSortTap,
    this.selectedCategory,
    this.searchQuery = '',
  });

  final ProductSortOption sortOption;
  final VoidCallback onSortTap;
  final String? selectedCategory;
  final String searchQuery;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final sectionTitle = searchQuery.trim().isNotEmpty
        ? 'Search Results'
        : selectedCategory != null
            ? Formatters.formatCategoryName(selectedCategory!)
            : 'Popular Products';

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.md,
        AppSpacing.lg,
        AppSpacing.xs,
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              sectionTitle,
              style: textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          InkWell(
            onTap: onSortTap,
            borderRadius: AppRadius.badge,
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.xs,
                vertical: AppSpacing.xs,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Sort: ${sortOption.label}',
                    style: textTheme.bodySmall?.copyWith(
                      color: AppColors.textSecondary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(width: 2),
                  const Icon(
                    Icons.keyboard_arrow_down_rounded,
                    size: 18,
                    color: AppColors.textSecondary,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _OfflineBanner extends StatelessWidget {
  const _OfflineBanner({required this.onRefresh});

  final VoidCallback onRefresh;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Container(
      width: double.infinity,
      color: AppColors.warningLight,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.sm,
      ),
      child: Row(
        children: [
          const Icon(
            Icons.cloud_off_rounded,
            size: 16,
            color: Color(0xFFB45309),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              'Offline mode • Showing cached products',
              style: textTheme.labelMedium?.copyWith(
                color: const Color(0xFF92400E),
              ),
            ),
          ),
          GestureDetector(
            onTap: onRefresh,
            child: Text(
              'Retry',
              style: textTheme.labelMedium?.copyWith(
                color: AppColors.primary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

