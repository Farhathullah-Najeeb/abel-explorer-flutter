import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../app/router/app_router.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/app_error_widget.dart';
import '../../../../core/widgets/app_loader.dart';
import '../../domain/entities/product.dart';
import '../providers/product_providers.dart';
import '../widgets/product_image_gallery.dart';
import '../widgets/product_rating.dart';

class ProductDetailsScreen extends ConsumerStatefulWidget {
  const ProductDetailsScreen({
    super.key,
    required this.productId,
  });

  final int productId;

  @override
  ConsumerState<ProductDetailsScreen> createState() =>
      _ProductDetailsScreenState();
}

class _ProductDetailsScreenState extends ConsumerState<ProductDetailsScreen> {
  final GlobalKey _tabsKey = GlobalKey();
  int _quantity = 1;
  int _selectedTab = 0;
  bool _descriptionExpanded = false;

  void _openReviewsTab() {
    setState(() => _selectedTab = 2);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final ctx = _tabsKey.currentContext;
      if (ctx != null) {
        Scrollable.ensureVisible(
          ctx,
          duration: const Duration(milliseconds: 280),
          curve: Curves.easeOutCubic,
        );
      }
    });
  }

  void _handleBuyNow(Product product) {
    ref.read(cartProvider.notifier).add(product, quantity: _quantity);
    context.push(AppRoutes.cart);
  }

  @override
  Widget build(BuildContext context) {
    final detailsAsync = ref.watch(productDetailsProvider(widget.productId));
    final savedProducts = ref.watch(savedProductsProvider);
    final isSaved = savedProducts.containsKey(widget.productId);

    return Scaffold(
      backgroundColor: AppColors.surface,
      body: detailsAsync.when(
        loading: () => const SafeArea(child: _ProductDetailsSkeleton()),
        error: (error, _) {
          final isNotFound = error is NotFoundFailure;
          final message = error is Failure
              ? error.message
              : 'Unable to load product details.';
          return Scaffold(
            appBar: AppBar(title: const Text('Product Details')),
            body: AppErrorWidget(
              title: isNotFound ? 'Product not found' : 'Something went wrong',
              message: message,
              icon: isNotFound
                  ? Icons.search_off_rounded
                  : Icons.wifi_off_rounded,
              onRetry: () =>
                  ref.invalidate(productDetailsProvider(widget.productId)),
            ),
          );
        },
        data: (result) {
          final product = result.product;
          final isFromCache = result.isFromCache;
          final originalPrice = Formatters.calculateOriginalPrice(
            price: product.price,
            discountPercentage: product.discountPercentage,
          );
          final hasDiscount =
              originalPrice != null && product.discountPercentage >= 1;

          return Column(
            children: [
              Expanded(
                child: Stack(
                  children: [
                    Positioned(
                      top: 0,
                      left: 0,
                      right: 0,
                      height: 360,
                      child: Container(
                        color: const Color(0xFF1A0F3C),
                        child: Image.asset(
                          'assets/images/header_bg.jpg',
                          fit: BoxFit.cover,
                          alignment: Alignment.topCenter,
                          errorBuilder: (_, _, _) => const SizedBox.shrink(),
                        ),
                      ),
                    ),
                    RefreshIndicator(
                      color: AppColors.primary,
                      onRefresh: () => ref.refresh(
                        productDetailsProvider(widget.productId).future,
                      ),
                      child: SingleChildScrollView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.only(bottom: AppSpacing.xxl),
                        child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ProductImageGallery(
                          images: product.galleryImages,
                          heroTag: 'product-image-${product.id}',
                          topOverlay: SafeArea(
                            bottom: false,
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: AppSpacing.lg,
                                vertical: AppSpacing.sm,
                              ),
                              child: Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  _GlassCircleButton(
                                    icon: Icons.arrow_back_rounded,
                                    tooltip: 'Back',
                                    onTap: () => Navigator.of(context).maybePop(),
                                  ),
                                  Row(
                                    children: [
                                      _GlassCircleButton(
                                        icon: Icons.share_outlined,
                                        tooltip: 'Share product',
                                        onTap: () async {
                                          final text =
                                              '${product.title} - ${Formatters.formatPrice(product.price)}';
                                          await Clipboard.setData(
                                            ClipboardData(text: text),
                                          );
                                          if (!context.mounted) return;
                                          ScaffoldMessenger.of(context)
                                              .showSnackBar(
                                            const SnackBar(
                                              content: Text(
                                                'Product link info copied',
                                              ),
                                              duration: Duration(seconds: 2),
                                            ),
                                          );
                                        },
                                      ),
                                      const SizedBox(width: AppSpacing.sm),
                                      _GlassCircleButton(
                                        icon: isSaved
                                            ? Icons.favorite_rounded
                                            : Icons.favorite_border_rounded,
                                        iconColor: isSaved
                                            ? AppColors.error
                                            : Colors.white,
                                        tooltip: isSaved
                                            ? 'Remove from saved'
                                            : 'Save product',
                                        onTap: () => ref
                                            .read(
                                              savedProductsProvider.notifier,
                                            )
                                            .toggle(product),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        if (isFromCache)
                          Container(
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
                                    'Offline mode • Showing cached product details',
                                    style: Theme.of(context)
                                        .textTheme
                                        .labelMedium
                                        ?.copyWith(
                                          color: const Color(0xFF92400E),
                                        ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        Center(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 840),
                            child: Container(
                              decoration: const BoxDecoration(
                                color: AppColors.surface,
                                borderRadius: BorderRadius.vertical(
                                  top: Radius.circular(28),
                                ),
                              ),
                              padding: const EdgeInsets.fromLTRB(
                                AppSpacing.lg,
                                AppSpacing.lg,
                                AppSpacing.lg,
                                AppSpacing.lg,
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 10,
                                          vertical: 4,
                                        ),
                                        decoration: BoxDecoration(
                                          color: AppColors.lavenderSurface,
                                          borderRadius: BorderRadius.circular(
                                            AppRadius.pill,
                                          ),
                                        ),
                                        child: Text(
                                          Formatters.formatCategoryName(
                                            product.category,
                                          ),
                                          style: Theme.of(context)
                                              .textTheme
                                              .labelSmall
                                              ?.copyWith(
                                                color: AppColors.primary,
                                                fontWeight: FontWeight.w700,
                                              ),
                                        ),
                                      ),
                                      Material(
                                        color: AppColors.surfaceVariant,
                                        shape: const CircleBorder(),
                                        child: InkWell(
                                          onTap: () => ref
                                              .read(
                                                savedProductsProvider.notifier,
                                              )
                                              .toggle(product),
                                          customBorder: const CircleBorder(),
                                          child: Container(
                                            width: 36,
                                            height: 36,
                                            decoration: BoxDecoration(
                                              shape: BoxShape.circle,
                                              border: Border.all(
                                                color: AppColors.border,
                                              ),
                                            ),
                                            child: Icon(
                                              isSaved
                                                  ? Icons.favorite_rounded
                                                  : Icons
                                                      .favorite_border_rounded,
                                              size: 18,
                                              color: isSaved
                                                  ? AppColors.error
                                                  : AppColors.textPrimary,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: AppSpacing.xs),
                                  Text(
                                    product.title,
                                    style: Theme.of(context)
                                        .textTheme
                                        .headlineSmall
                                        ?.copyWith(fontWeight: FontWeight.w800),
                                  ),
                                  if (product.brand != null &&
                                      product.brand!.trim().isNotEmpty) ...[
                                    const SizedBox(height: 4),
                                    Text(
                                      'by ${product.brand!}',
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodyMedium
                                          ?.copyWith(
                                            color: AppColors.textSecondary,
                                          ),
                                    ),
                                  ],
                                  if (product.description.trim().isNotEmpty) ...[
                                    const SizedBox(height: AppSpacing.xs + 2),
                                    Text(
                                      product.description.trim(),
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodyMedium
                                          ?.copyWith(
                                            color: AppColors.textSecondary,
                                            height: 1.4,
                                          ),
                                    ),
                                  ],
                                  const SizedBox(height: AppSpacing.md),
                                  _RatingAndStockRow(
                                    product: product,
                                    onReviewsTap: product.reviews.isEmpty
                                        ? null
                                        : _openReviewsTab,
                                  ),
                                  const SizedBox(height: AppSpacing.md),
                                  Wrap(
                                    crossAxisAlignment:
                                        WrapCrossAlignment.center,
                                    spacing: AppSpacing.sm,
                                    runSpacing: AppSpacing.xs,
                                    children: [
                                      Text(
                                        Formatters.formatPrice(product.price),
                                        style: Theme.of(context)
                                            .textTheme
                                            .headlineSmall
                                            ?.copyWith(
                                              fontSize: 26,
                                              fontWeight: FontWeight.w800,
                                              color: AppColors.textPrimary,
                                            ),
                                      ),
                                      if (hasDiscount) ...[
                                        Text(
                                          Formatters.formatPrice(originalPrice),
                                          style: Theme.of(context)
                                              .textTheme
                                              .bodyLarge
                                              ?.copyWith(
                                                color: AppColors.textTertiary,
                                                decoration:
                                                    TextDecoration.lineThrough,
                                                decorationColor:
                                                    AppColors.textTertiary,
                                              ),
                                        ),
                                        _DiscountBadgePill(
                                          discountPercentage:
                                              product.discountPercentage,
                                        ),
                                      ],
                                    ],
                                  ),
                                  const SizedBox(height: AppSpacing.lg),
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            product.availabilityStatus ??
                                                (product.stock > 0
                                                    ? 'In Stock'
                                                    : 'Out of Stock'),
                                            style: Theme.of(context)
                                                .textTheme
                                                .titleSmall
                                                ?.copyWith(
                                                  color: product.stock > 0
                                                      ? AppColors.success
                                                      : AppColors.error,
                                                  fontWeight: FontWeight.w700,
                                                ),
                                          ),
                                          if (product.sku != null &&
                                              product.sku!.trim().isNotEmpty)
                                            Text(
                                              'SKU: ${product.sku}',
                                              style: Theme.of(context)
                                                  .textTheme
                                                  .bodySmall,
                                            ),
                                        ],
                                      ),
                                      Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.end,
                                        children: [
                                          Text(
                                            'Quantity',
                                            style: Theme.of(context)
                                                .textTheme
                                                .labelMedium
                                                ?.copyWith(
                                                  color: AppColors.textPrimary,
                                                ),
                                          ),
                                          const SizedBox(height: 6),
                                          _QuantityStepper(
                                            quantity: _quantity,
                                            onDecrement: _quantity > 1
                                                ? () =>
                                                    setState(() => _quantity--)
                                                : null,
                                            onIncrement: product.stock >
                                                    _quantity
                                                ? () =>
                                                    setState(() => _quantity++)
                                                : null,
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                  _HighlightsStrip(product: product),
                                  const SizedBox(height: AppSpacing.lg),
                                  KeyedSubtree(
                                    key: _tabsKey,
                                    child: _DetailsTabBar(
                                      selectedTab: _selectedTab,
                                      reviewCount: product.reviews.length,
                                      onTabSelected: (index) =>
                                          setState(() => _selectedTab = index),
                                    ),
                                  ),
                                  const SizedBox(height: AppSpacing.md),
                                  AnimatedSwitcher(
                                    duration: const Duration(milliseconds: 200),
                                    child: KeyedSubtree(
                                      key: ValueKey(_selectedTab),
                                      child: _selectedTab == 0
                                          ? _DescriptionTab(
                                              description: product.description,
                                              tags: product.tags,
                                              expanded: _descriptionExpanded,
                                              onToggle: () => setState(
                                                () => _descriptionExpanded =
                                                    !_descriptionExpanded,
                                              ),
                                            )
                                          : _selectedTab == 1
                                              ? _SpecificationsList(
                                                  product: product,
                                                )
                                              : _ReviewsList(
                                                  rating: product.rating,
                                                  reviews: product.reviews,
                                                ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                  ],
                ),
              ),
              _StickyBottomBar(
                unitPrice: product.price,
                originalUnitPrice: originalPrice,
                discountPercentage: product.discountPercentage,
                quantity: _quantity,
                inStock: product.stock > 0,
                onAddToCart: product.stock > 0
                    ? () {
                        ref
                            .read(cartProvider.notifier)
                            .add(product, quantity: _quantity);
                        ScaffoldMessenger.of(context)
                          ..hideCurrentSnackBar()
                          ..showSnackBar(
                            SnackBar(
                              content: Text(
                                'Added $_quantity × ${product.title} to bag',
                              ),
                              duration: const Duration(seconds: 2),
                            ),
                          );
                      }
                    : null,
                onBuyNow:
                    product.stock > 0 ? () => _handleBuyNow(product) : null,
              ),
            ],
          );
        },
      ),
    );
  }
}

class _GlassCircleButton extends StatelessWidget {
  const _GlassCircleButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
    this.iconColor = Colors.white,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;
  final Color iconColor;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: const Color(0xFF1E1140).withValues(alpha: 0.45),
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
                color: const Color(0xFFC4B5FD).withValues(alpha: 0.45),
              ),
            ),
            alignment: Alignment.center,
            child: Icon(icon, color: iconColor, size: 20),
          ),
        ),
      ),
    );
  }
}

class _RatingAndStockRow extends StatelessWidget {
  const _RatingAndStockRow({
    required this.product,
    this.onReviewsTap,
  });

  final Product product;
  final VoidCallback? onReviewsTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Row(
      children: [
        InkWell(
          onTap: onReviewsTap,
          borderRadius: AppRadius.badge,
          child: ProductRating(
            rating: product.rating,
            reviewCount:
                product.reviews.isNotEmpty ? product.reviews.length : null,
            compact: false,
          ),
        ),
        if (product.stock > 0) ...[
          Container(
            margin: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
            width: 1,
            height: 14,
            color: AppColors.border,
          ),
          const Icon(
            Icons.local_fire_department_rounded,
            size: 16,
            color: AppColors.warning,
          ),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              '${product.stock} available',
              overflow: TextOverflow.ellipsis,
              style: textTheme.bodyMedium?.copyWith(
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _DiscountBadgePill extends StatelessWidget {
  const _DiscountBadgePill({required this.discountPercentage});

  final double discountPercentage;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.error,
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Text(
        Formatters.formatDiscountOff(discountPercentage),
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w700,
            ),
      ),
    );
  }
}

class _QuantityStepper extends StatelessWidget {
  const _QuantityStepper({
    required this.quantity,
    required this.onDecrement,
    required this.onIncrement,
  });

  final int quantity;
  final VoidCallback? onDecrement;
  final VoidCallback? onIncrement;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 38,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.pill),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            visualDensity: VisualDensity.compact,
            onPressed: onDecrement,
            icon: const Icon(Icons.remove_rounded, size: 17),
            color: AppColors.textPrimary,
          ),
          SizedBox(
            width: 24,
            child: Text(
              '$quantity',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
            ),
          ),
          IconButton(
            visualDensity: VisualDensity.compact,
            onPressed: onIncrement,
            icon: const Icon(Icons.add_rounded, size: 17),
            color: AppColors.textPrimary,
          ),
        ],
      ),
    );
  }
}

class _HighlightsStrip extends StatelessWidget {
  const _HighlightsStrip({required this.product});

  final Product product;

  @override
  Widget build(BuildContext context) {
    final items = <(IconData, String)>[
      if (product.shippingInformation != null &&
          product.shippingInformation!.trim().isNotEmpty)
        (Icons.local_shipping_outlined, product.shippingInformation!.trim()),
      if (product.warrantyInformation != null &&
          product.warrantyInformation!.trim().isNotEmpty)
        (Icons.verified_user_outlined, product.warrantyInformation!.trim()),
      if (product.returnPolicy != null &&
          product.returnPolicy!.trim().isNotEmpty)
        (Icons.assignment_return_outlined, product.returnPolicy!.trim()),
      if (product.weight != null)
        (Icons.scale_outlined, '${product.weight} g'),
    ];

    if (items.isEmpty) return const SizedBox.shrink();

    return Container(
      margin: const EdgeInsets.only(top: AppSpacing.lg),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.md,
      ),
      decoration: BoxDecoration(
        color: AppColors.lavenderSurface.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: items
            .map(
              (item) => Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Column(
                    children: [
                      Icon(item.$1, size: 20, color: AppColors.primary),
                      const SizedBox(height: 6),
                      Text(
                        item.$2,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                              color: AppColors.textPrimary,
                              fontWeight: FontWeight.w500,
                              height: 1.2,
                            ),
                      ),
                    ],
                  ),
                ),
              ),
            )
            .toList(),
      ),
    );
  }
}

class _DetailsTabBar extends StatelessWidget {
  const _DetailsTabBar({
    required this.selectedTab,
    required this.reviewCount,
    required this.onTabSelected,
  });

  final int selectedTab;
  final int reviewCount;
  final ValueChanged<int> onTabSelected;

  @override
  Widget build(BuildContext context) {
    final tabs = [
      'Description',
      'Specifications',
      reviewCount > 0 ? 'Reviews ($reviewCount)' : 'Reviews',
    ];

    return Container(
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: AppColors.border)),
      ),
      child: Row(
        children: List.generate(tabs.length, (index) {
          final isSelected = index == selectedTab;
          return Expanded(
            child: InkWell(
              onTap: () => onTabSelected(index),
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
                decoration: BoxDecoration(
                  border: Border(
                    bottom: BorderSide(
                      color:
                          isSelected ? AppColors.primary : Colors.transparent,
                      width: 2.5,
                    ),
                  ),
                ),
                child: Text(
                  tabs[index],
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        color: isSelected
                            ? AppColors.primary
                            : AppColors.textSecondary,
                        fontWeight:
                            isSelected ? FontWeight.w700 : FontWeight.w500,
                      ),
                ),
              ),
            ),
          );
        }),
      ),
    );
  }
}

class _DescriptionTab extends StatelessWidget {
  const _DescriptionTab({
    required this.description,
    required this.tags,
    required this.expanded,
    required this.onToggle,
  });

  final String description;
  final List<String> tags;
  final bool expanded;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final text =
        description.trim().isNotEmpty ? description : 'No description available.';
    final isLong = text.length > 160;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  text,
                  maxLines: isLong && !expanded ? 3 : null,
                  overflow: isLong && !expanded
                      ? TextOverflow.ellipsis
                      : TextOverflow.visible,
                  style: textTheme.bodyMedium?.copyWith(
                    color: AppColors.textSecondary,
                    height: 1.5,
                  ),
                ),
              ),
              if (isLong)
                IconButton(
                  visualDensity: VisualDensity.compact,
                  onPressed: onToggle,
                  icon: Icon(
                    expanded
                        ? Icons.keyboard_arrow_up_rounded
                        : Icons.keyboard_arrow_down_rounded,
                    color: AppColors.textSecondary,
                  ),
                ),
            ],
          ),
          if (tags.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.md),
            Wrap(
              spacing: AppSpacing.xs + 2,
              runSpacing: AppSpacing.xs + 2,
              children: tags
                  .where((t) => t.trim().isNotEmpty)
                  .map(
                    (tag) => Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(AppRadius.pill),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Text(
                        '#${tag.trim()}',
                        style: textTheme.labelSmall?.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ),
                  )
                  .toList(),
            ),
          ],
        ],
      ),
    );
  }
}

class _SpecificationsList extends StatelessWidget {
  const _SpecificationsList({required this.product});

  final Product product;

  @override
  Widget build(BuildContext context) {
    final rows = <(String, String)>[
      ('Category', Formatters.formatCategoryName(product.category)),
      if (product.brand != null && product.brand!.trim().isNotEmpty)
        ('Brand', product.brand!.trim()),
      if (product.sku != null && product.sku!.trim().isNotEmpty)
        ('SKU', product.sku!.trim()),
      ('Stock Quantity', '${product.stock} units'),
      if (product.minimumOrderQuantity != null)
        ('Min. Order Qty', '${product.minimumOrderQuantity} units'),
      if (product.weight != null) ('Weight', '${product.weight} g'),
      if (product.dimensions != null &&
          product.dimensions!.formatted.isNotEmpty)
        ('Dimensions', product.dimensions!.formatted),
      if (product.warrantyInformation != null &&
          product.warrantyInformation!.trim().isNotEmpty)
        ('Warranty', product.warrantyInformation!.trim()),
      if (product.shippingInformation != null &&
          product.shippingInformation!.trim().isNotEmpty)
        ('Shipping', product.shippingInformation!.trim()),
      if (product.returnPolicy != null &&
          product.returnPolicy!.trim().isNotEmpty)
        ('Return Policy', product.returnPolicy!.trim()),
    ];

    final textTheme = Theme.of(context).textTheme;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
      child: Column(
        children: List.generate(rows.length, (index) {
          final (label, value) = rows[index];
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 120,
                  child: Text(
                    label,
                    style: textTheme.bodySmall?.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Text(
                    value,
                    style: textTheme.bodyMedium?.copyWith(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          );
        }),
      ),
    );
  }
}

class _ReviewsList extends StatelessWidget {
  const _ReviewsList({
    required this.rating,
    required this.reviews,
  });

  final double rating;
  final List<ProductReview> reviews;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    if (reviews.isEmpty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(AppSpacing.lg),
        decoration: BoxDecoration(
          color: AppColors.background,
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
        child: const Text('No customer reviews yet.'),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: double.infinity,
          margin: const EdgeInsets.only(bottom: AppSpacing.sm),
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: BoxDecoration(
            color: AppColors.lavenderSurface.withValues(alpha: 0.55),
            borderRadius: BorderRadius.circular(AppRadius.md),
          ),
          child: Row(
            children: [
              Text(
                rating.toStringAsFixed(1),
                style: textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              const Icon(
                Icons.star_rounded,
                size: 22,
                color: AppColors.warning,
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Text(
                  'Based on ${reviews.length} customer ${reviews.length == 1 ? 'review' : 'reviews'}',
                  style: textTheme.bodySmall?.copyWith(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
        ...List.generate(reviews.length, (index) {
        final review = reviews[index];
        final formattedDate = Formatters.formatDate(review.date);
        final initial = review.reviewerName.trim().isNotEmpty
            ? review.reviewerName.trim()[0].toUpperCase()
            : 'V';

        return Container(
          margin: EdgeInsets.only(
            bottom: index == reviews.length - 1 ? 0 : AppSpacing.sm,
          ),
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: BoxDecoration(
            color: AppColors.background,
            borderRadius: BorderRadius.circular(AppRadius.md),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    radius: 14,
                    backgroundColor: AppColors.lavenderSurface,
                    child: Text(
                      initial,
                      style: textTheme.labelSmall?.copyWith(
                        color: AppColors.primary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      review.reviewerName,
                      style: textTheme.titleSmall,
                    ),
                  ),
                  if (formattedDate.isNotEmpty)
                    Text(
                      formattedDate,
                      style: textTheme.bodySmall?.copyWith(
                        color: AppColors.textTertiary,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: AppSpacing.xs),
              Row(
                children: List.generate(5, (starIndex) {
                  return Icon(
                    starIndex < review.rating
                        ? Icons.star_rounded
                        : Icons.star_outline_rounded,
                    size: 16,
                    color: AppColors.warning,
                  );
                }),
              ),
              if (review.comment.trim().isNotEmpty) ...[
                const SizedBox(height: AppSpacing.xs),
                Text(
                  review.comment,
                  style: textTheme.bodyMedium?.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ],
          ),
        );
      }),
      ],
    );
  }
}

class _StickyBottomBar extends StatelessWidget {
  const _StickyBottomBar({
    required this.unitPrice,
    required this.originalUnitPrice,
    required this.discountPercentage,
    required this.quantity,
    required this.inStock,
    required this.onAddToCart,
    required this.onBuyNow,
  });

  final double unitPrice;
  final double? originalUnitPrice;
  final double discountPercentage;
  final int quantity;
  final bool inStock;
  final VoidCallback? onAddToCart;
  final VoidCallback? onBuyNow;

  @override
  Widget build(BuildContext context) {
    final total = Formatters.formatPrice(unitPrice * quantity);
    final originalTotal = originalUnitPrice != null
        ? Formatters.formatPrice(originalUnitPrice! * quantity)
        : null;
    final hasDiscount = originalTotal != null && discountPercentage >= 1;

    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface.withValues(alpha: 0.96),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        border: const Border(top: BorderSide(color: AppColors.border)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x14111827),
            blurRadius: 18,
            offset: Offset(0, -6),
          ),
        ],
      ),
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.md,
        AppSpacing.lg,
        AppSpacing.md,
      ),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  total,
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                ),
                if (hasDiscount)
                  Row(
                    children: [
                      Text(
                        originalTotal,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: AppColors.textTertiary,
                              decoration: TextDecoration.lineThrough,
                              decorationColor: AppColors.textTertiary,
                            ),
                      ),
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.error,
                          borderRadius: BorderRadius.circular(AppRadius.pill),
                        ),
                        child: Text(
                          Formatters.formatDiscountOff(discountPercentage),
                          style:
                              Theme.of(context).textTheme.labelSmall?.copyWith(
                                    color: Colors.white,
                                    fontSize: 9,
                                    fontWeight: FontWeight.w700,
                                  ),
                        ),
                      ),
                    ],
                  ),
              ],
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: SizedBox(
                height: 46,
                child: ElevatedButton.icon(
                  onPressed: onAddToCart,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.lavenderSurface,
                    foregroundColor: AppColors.textPrimary,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    textStyle: Theme.of(context).textTheme.labelMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                          fontSize: 13,
                        ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppRadius.pill),
                    ),
                  ),
                  icon: const Icon(Icons.shopping_cart_outlined, size: 16),
                  label: Text(
                    inStock ? 'Add to Cart' : 'Unavailable',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: SizedBox(
                height: 46,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: inStock
                        ? const LinearGradient(
                            colors: [Color(0xFF8B5CF6), Color(0xFF6D28D9)],
                          )
                        : null,
                    color: inStock ? null : AppColors.border,
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                  ),
                  child: ElevatedButton.icon(
                    onPressed: onBuyNow,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.transparent,
                      shadowColor: Colors.transparent,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(AppRadius.pill),
                      ),
                    ),
                    icon: const Icon(Icons.bolt_rounded, size: 17),
                    label: const Text(
                      'Buy Now',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProductDetailsSkeleton extends StatelessWidget {
  const _ProductDetailsSkeleton();

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ShimmerBox(
            width: double.infinity,
            height: 310,
            borderRadius: AppRadius.card,
          ),
          const SizedBox(height: AppSpacing.xl),
          const ShimmerBox(width: 220, height: 26),
          const SizedBox(height: AppSpacing.sm),
          const ShimmerBox(width: 120, height: 18),
          const SizedBox(height: AppSpacing.lg),
          const ShimmerBox(width: 160, height: 30),
          const SizedBox(height: AppSpacing.xl),
          ShimmerBox(
            width: double.infinity,
            height: 120,
            borderRadius: AppRadius.card,
          ),
        ],
      ),
    );
  }
}
