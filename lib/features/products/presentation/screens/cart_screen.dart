import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../app/router/app_router.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/app_empty_widget.dart';
import '../providers/product_providers.dart';

class CartScreen extends ConsumerWidget {
  const CartScreen({super.key});

  void _showDemoCheckoutDialog(BuildContext context, WidgetRef ref) {
    final total = ref.read(cartSubtotalProvider);
    final count = ref.read(cartTotalCountProvider);

    showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: AppRadius.card),
          title: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: AppColors.lavenderSurface,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.shopping_bag_outlined,
                  color: AppColors.primary,
                  size: 20,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              const Expanded(child: Text('Demo Checkout')),
            ],
          ),
          content: Text(
            'This is a demo storefront powered by the DummyJSON mock API.\n\n'
            'Bag summary: $count ${count == 1 ? 'item' : 'items'} • '
            '${Formatters.formatPrice(total)}.\n\n'
            'No real payment or order placement is performed.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Continue Shopping'),
            ),
            ElevatedButton(
              onPressed: () {
                ref.read(cartProvider.notifier).clear();
                Navigator.of(dialogContext).pop();
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
              ),
              child: const Text('Clear Demo Bag'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cartMap = ref.watch(cartProvider);
    final items = cartMap.values.toList();
    final totalCount = ref.watch(cartTotalCountProvider);
    final subtotal = ref.watch(cartSubtotalProvider);
    final discountSavings = ref.watch(cartDiscountSavingsProvider);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: Column(
          children: [
            _CartAppBar(
              itemCount: totalCount,
              hasItems: items.isNotEmpty,
              onBackTap: () {
                if (context.canPop()) {
                  context.pop();
                } else {
                  context.go(AppRoutes.products);
                }
              },
              onClearTap: () => ref.read(cartProvider.notifier).clear(),
            ),
            Expanded(
              child: Container(
                width: double.infinity,
                color: AppColors.background,
                child: Column(
                  children: [
                    const SizedBox(height: AppSpacing.sm),
                    Expanded(
                      child: items.isEmpty
                          ? AppEmptyWidget(
                              icon: Icons.shopping_bag_outlined,
                              title: 'Your bag is waiting',
                              message: "Discover something you'll love.",
                              actionLabel: 'Explore Products',
                              onAction: () {
                                ref.read(activeNavTabProvider.notifier).state =
                                    0;
                                if (context.canPop()) {
                                  context.pop();
                                } else {
                                  context.go(AppRoutes.products);
                                }
                              },
                            )
                          : ListView.separated(
                              padding: const EdgeInsets.fromLTRB(
                                AppSpacing.lg,
                                AppSpacing.xs,
                                AppSpacing.lg,
                                AppSpacing.lg,
                              ),
                              itemCount: items.length,
                              separatorBuilder: (_, _) =>
                                  const SizedBox(height: AppSpacing.md),
                              itemBuilder: (context, index) {
                                final item = items[index];
                                return CartProductCard(
                                  item: item,
                                  onTap: () => context
                                      .push('/products/${item.product.id}'),
                                  onDecrement: item.quantity > 1
                                      ? () => ref
                                          .read(cartProvider.notifier)
                                          .setQuantity(
                                            item.product.id,
                                            item.quantity - 1,
                                          )
                                      : null,
                                  onIncrement: (item.product.stock <= 0 ||
                                          item.quantity < item.product.stock)
                                      ? () => ref
                                          .read(cartProvider.notifier)
                                          .setQuantity(
                                            item.product.id,
                                            item.quantity + 1,
                                          )
                                      : null,
                                  onRemove: () => ref
                                      .read(cartProvider.notifier)
                                      .remove(item.product.id),
                                );
                              },
                            ),
                    ),
                    if (items.isNotEmpty)
                      _CartBottomSummary(
                        totalCount: totalCount,
                        subtotal: subtotal,
                        discountSavings: discountSavings,
                        onCheckoutTap: () =>
                            _showDemoCheckoutDialog(context, ref),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CartAppBar extends StatelessWidget {
  const _CartAppBar({
    required this.itemCount,
    required this.hasItems,
    required this.onBackTap,
    required this.onClearTap,
  });

  final int itemCount;
  final bool hasItems;
  final VoidCallback onBackTap;
  final VoidCallback onClearTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Stack(
      children: [
        Positioned.fill(
          child: Container(
            color: AppColors.deepPurple,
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
                colors: [
                  AppColors.deepPurple.withValues(alpha: 0.35),
                  AppColors.deepPurple.withValues(alpha: 0.72),
                ],
              ),
            ),
          ),
        ),
        SafeArea(
          bottom: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.sm,
              AppSpacing.lg,
              AppSpacing.lg,
            ),
            child: Row(
              children: [
                Material(
                  color: Colors.black.withValues(alpha: 0.28),
                  shape: const CircleBorder(),
                  child: InkWell(
                    onTap: onBackTap,
                    customBorder: const CircleBorder(),
                    child: Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.24),
                        ),
                      ),
                      child: const Icon(
                        Icons.arrow_back_rounded,
                        color: Colors.white,
                        size: 20,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Shopping Bag',
                        style: textTheme.titleLarge?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        itemCount == 0
                            ? 'Your bag is empty'
                            : '$itemCount ${itemCount == 1 ? 'item' : 'items'} ready',
                        style: textTheme.bodySmall?.copyWith(
                          color: Colors.white.withValues(alpha: 0.8),
                        ),
                      ),
                    ],
                  ),
                ),
                if (hasItems)
                  Material(
                    color: Colors.white.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                    child: InkWell(
                      onTap: onClearTap,
                      borderRadius: BorderRadius.circular(AppRadius.pill),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 8,
                        ),
                        child: Text(
                          'Clear',
                          style: textTheme.labelMedium?.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class CartProductCard extends StatelessWidget {
  const CartProductCard({
    super.key,
    required this.item,
    required this.onTap,
    required this.onDecrement,
    required this.onIncrement,
    required this.onRemove,
  });

  final CartItem item;
  final VoidCallback onTap;
  final VoidCallback? onDecrement;
  final VoidCallback? onIncrement;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final product = item.product;
    final imageUrl = product.thumbnail ??
        (product.images.isNotEmpty ? product.images.first : null);
    final subtitleLabel = (product.brand != null && product.brand!.isNotEmpty)
        ? product.brand!
        : Formatters.formatCategoryName(product.category);

    return Material(
      color: AppColors.surface,
      borderRadius: AppRadius.card,
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadius.card,
        child: Container(
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: BoxDecoration(
            borderRadius: AppRadius.card,
            border: Border.all(color: AppColors.border),
            boxShadow: AppElevation.subtle,
          ),
          child: Row(
            children: [
              Container(
                width: 68,
                height: 68,
                decoration: BoxDecoration(
                  color: AppColors.background,
                  borderRadius: BorderRadius.circular(12),
                ),
                padding: const EdgeInsets.all(6),
                child: imageUrl == null || imageUrl.trim().isEmpty
                    ? const Icon(
                        Icons.image_not_supported_outlined,
                        color: AppColors.textTertiary,
                      )
                    : CachedNetworkImage(
                        imageUrl: imageUrl,
                        fit: BoxFit.contain,
                        placeholder: (_, _) => const SizedBox.shrink(),
                        errorWidget: (_, _, _) => const Icon(
                          Icons.broken_image_outlined,
                          color: AppColors.textTertiary,
                        ),
                      ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      product.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitleLabel,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.bodySmall,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      Formatters.formatPrice(product.price),
                      style: textTheme.titleSmall?.copyWith(
                        color: AppColors.primary,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              CartQuantitySelector(
                quantity: item.quantity,
                onDecrement: onDecrement,
                onIncrement: onIncrement,
              ),
              IconButton(
                tooltip: 'Remove item',
                visualDensity: VisualDensity.compact,
                onPressed: onRemove,
                icon: const Icon(
                  Icons.delete_outline_rounded,
                  color: AppColors.textSecondary,
                  size: 20,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class CartQuantitySelector extends StatelessWidget {
  const CartQuantitySelector({
    super.key,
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
      height: 34,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.pill),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          InkWell(
            onTap: onDecrement,
            borderRadius: BorderRadius.circular(AppRadius.pill),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
              child: Icon(
                Icons.remove_rounded,
                size: 16,
                color: onDecrement != null
                    ? AppColors.textPrimary
                    : AppColors.textTertiary,
              ),
            ),
          ),
          SizedBox(
            width: 20,
            child: Text(
              '$quantity',
              textAlign: TextAlign.center,
              style: Theme.of(context)
                  .textTheme
                  .labelMedium
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
          ),
          InkWell(
            onTap: onIncrement,
            borderRadius: BorderRadius.circular(AppRadius.pill),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
              child: Icon(
                Icons.add_rounded,
                size: 16,
                color: onIncrement != null
                    ? AppColors.textPrimary
                    : AppColors.textTertiary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CartBottomSummary extends StatelessWidget {
  const _CartBottomSummary({
    required this.totalCount,
    required this.subtotal,
    required this.discountSavings,
    required this.onCheckoutTap,
  });

  final int totalCount;
  final double subtotal;
  final double discountSavings;
  final VoidCallback onCheckoutTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.border)),
        boxShadow: [
          BoxShadow(
            color: Color(0x0F17152A),
            blurRadius: 16,
            offset: Offset(0, -4),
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
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Order Summary',
              style: textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: AppSpacing.sm),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Subtotal ($totalCount ${totalCount == 1 ? 'item' : 'items'})',
                  style: textTheme.bodyMedium,
                ),
                Text(
                  Formatters.formatPrice(subtotal),
                  style: textTheme.titleSmall,
                ),
              ],
            ),
            if (discountSavings >= 0.01) ...[
              const SizedBox(height: 4),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Discount Savings', style: textTheme.bodyMedium),
                  Text(
                    '-${Formatters.formatPrice(discountSavings)}',
                    style: textTheme.labelMedium?.copyWith(
                      color: AppColors.success,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ],
            const Divider(height: AppSpacing.lg),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Total',
                  style: textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  Formatters.formatPrice(subtotal),
                  style: textTheme.titleLarge?.copyWith(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: AppColors.primaryGradient,
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                ),
                child: ElevatedButton.icon(
                  onPressed: onCheckoutTap,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.transparent,
                    shadowColor: Colors.transparent,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppRadius.pill),
                    ),
                  ),
                  icon: const Icon(Icons.shopping_cart_outlined, size: 18),
                  label: const Text('Proceed to Checkout'),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
