import 'package:flutter/material.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../core/widgets/app_loader.dart';
import '../../domain/entities/product.dart';
import 'product_card.dart';

class ProductGrid extends StatelessWidget {
  const ProductGrid({
    super.key,
    required this.products,
    required this.onProductTap,
    required this.hasMore,
    required this.isLoadingMore,
    this.paginationError,
    this.onRetryLoadMore,
  });

  final List<Product> products;
  final ValueChanged<Product> onProductTap;
  final bool hasMore;
  final bool isLoadingMore;
  final String? paginationError;
  final VoidCallback? onRetryLoadMore;

  int _crossAxisCount(double width) {
    if (width >= 1000) return 4;
    if (width >= 680) return 3;
    return 2;
  }

  double _aspectRatio(double width) {
    if (width >= 680) return 0.68;
    return 0.63;
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final columns = _crossAxisCount(width);

    return SliverMainAxisGroup(
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.sm,
          ),
          sliver: SliverGrid(
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: columns,
              crossAxisSpacing: AppSpacing.md,
              mainAxisSpacing: AppSpacing.md,
              childAspectRatio: _aspectRatio(width),
            ),
            delegate: SliverChildBuilderDelegate(
              (context, index) {
                final product = products[index];
                return ProductCard(
                  key: ValueKey(product.id),
                  product: product,
                  onTap: () => onProductTap(product),
                );
              },
              childCount: products.length,
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: _PaginationFooter(
            hasMore: hasMore,
            isLoadingMore: isLoadingMore,
            paginationError: paginationError,
            onRetryLoadMore: onRetryLoadMore,
            itemCount: products.length,
          ),
        ),
      ],
    );
  }
}

class ProductGridSkeleton extends StatelessWidget {
  const ProductGridSkeleton({super.key, this.itemCount = 6});

  final int itemCount;

  int _crossAxisCount(double width) {
    if (width >= 1000) return 4;
    if (width >= 680) return 3;
    return 2;
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final columns = _crossAxisCount(width);

    return GridView.builder(
      padding: const EdgeInsets.all(AppSpacing.lg),
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: columns,
        crossAxisSpacing: AppSpacing.md,
        mainAxisSpacing: AppSpacing.md,
        childAspectRatio: 0.68,
      ),
      itemCount: itemCount,
      itemBuilder: (_, _) => const ProductCardSkeleton(),
    );
  }
}

class _PaginationFooter extends StatelessWidget {
  const _PaginationFooter({
    required this.hasMore,
    required this.isLoadingMore,
    required this.itemCount,
    this.paginationError,
    this.onRetryLoadMore,
  });

  final bool hasMore;
  final bool isLoadingMore;
  final String? paginationError;
  final VoidCallback? onRetryLoadMore;
  final int itemCount;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    if (isLoadingMore) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: AppSpacing.xl),
        child: AppLoader(size: 24),
      );
    }

    if (paginationError != null) {
      return Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          children: [
            Text(
              paginationError!,
              style: textTheme.bodySmall?.copyWith(color: AppColors.error),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppSpacing.sm),
            OutlinedButton.icon(
              onPressed: onRetryLoadMore,
              icon: const Icon(Icons.refresh_rounded, size: 16),
              label: const Text('Retry'),
            ),
          ],
        ),
      );
    }

    if (!hasMore && itemCount > 0) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.xl),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(width: 24, height: 1, color: AppColors.border),
            const SizedBox(width: AppSpacing.md),
            Text(
              'You’ve reached the end of the catalog',
              style: textTheme.bodySmall?.copyWith(
                color: AppColors.textTertiary,
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Container(width: 24, height: 1, color: AppColors.border),
          ],
        ),
      );
    }

    return const SizedBox(height: AppSpacing.lg);
  }
}
