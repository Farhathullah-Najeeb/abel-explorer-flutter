import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../core/utils/formatters.dart';
import '../../domain/entities/product.dart';
import '../providers/product_providers.dart';
import 'product_price.dart';
import 'product_rating.dart';

class ProductCard extends ConsumerWidget {
  const ProductCard({
    super.key,
    required this.product,
    required this.onTap,
  });

  final Product product;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textTheme = Theme.of(context).textTheme;
    final imageUrl = product.thumbnail ??
        (product.images.isNotEmpty ? product.images.first : null);
    final isSaved = ref.watch(
      savedProductsProvider.select((map) => map.containsKey(product.id)),
    );
    final inCart = ref.watch(
      cartProvider.select((map) => map.containsKey(product.id)),
    );
    final categoryLabel = Formatters.formatCategoryName(product.category);

    return Material(
      color: AppColors.surface,
      borderRadius: AppRadius.card,
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadius.card,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: AppRadius.card,
            border: Border.all(color: AppColors.border),
            boxShadow: AppElevation.card,
          ),
          padding: const EdgeInsets.all(AppSpacing.sm + 2),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Stack(
                  children: [
                    Container(
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: AppColors.surfaceVariant.withValues(alpha: 0.65),
                        borderRadius: BorderRadius.circular(AppRadius.md),
                      ),
                      padding: const EdgeInsets.all(AppSpacing.md),
                      child: Hero(
                        tag: 'product-image-${product.id}',
                        child: _ProductThumbnail(imageUrl: imageUrl),
                      ),
                    ),
                    if (product.discountPercentage >= 1)
                      Positioned(
                        top: AppSpacing.xs + 2,
                        left: AppSpacing.xs + 2,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.error,
                            borderRadius: BorderRadius.circular(AppRadius.pill),
                          ),
                          child: Text(
                            Formatters.formatDiscountOff(
                              product.discountPercentage,
                            ),
                            style: textTheme.labelSmall?.copyWith(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                              fontSize: 10,
                            ),
                          ),
                        ),
                      ),
                    Positioned(
                      top: 2,
                      right: 2,
                      child: Material(
                        color: Colors.transparent,
                        child: InkWell(
                          onTap: () => ref
                              .read(savedProductsProvider.notifier)
                              .toggle(product),
                          borderRadius: BorderRadius.circular(AppRadius.pill),
                          child: Padding(
                            padding: const EdgeInsets.all(5),
                            child: Icon(
                              isSaved
                                  ? Icons.favorite_rounded
                                  : Icons.favorite_border_rounded,
                              size: 19,
                              color: isSaved
                                  ? AppColors.error
                                  : AppColors.textPrimary,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              ProductRating(
                rating: product.rating,
                reviewCount:
                    product.reviews.isNotEmpty ? product.reviews.length : null,
              ),
              const SizedBox(height: 3),
              Text(
                categoryLabel,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: textTheme.labelSmall?.copyWith(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 2),
              SizedBox(
                height: 35,
                child: Text(
                  product.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.titleSmall?.copyWith(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w700,
                    height: 1.22,
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.xs + 2),
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: ProductPrice(
                        price: product.price,
                        discountPercentage: product.discountPercentage,
                      ),
                    ),
                  ),
                  if (product.stock > 0) ...[
                    const SizedBox(width: 8),
                    Material(
                      color: Colors.transparent,
                      borderRadius: BorderRadius.circular(10),
                      child: InkWell(
                        onTap: () {
                          ref.read(cartProvider.notifier).add(product);
                          ScaffoldMessenger.of(context)
                            ..hideCurrentSnackBar()
                            ..showSnackBar(
                              SnackBar(
                                content: Text('Added ${product.title} to bag'),
                                duration: const Duration(seconds: 1),
                              ),
                            );
                        },
                        borderRadius: BorderRadius.circular(10),
                        child: Ink(
                          width: 34,
                          height: 28,
                          decoration: BoxDecoration(
                            gradient: inCart
                                ? null
                                : const LinearGradient(
                                    colors: [
                                      Color(0xFF8B5CF6),
                                      Color(0xFF6D28D9),
                                    ],
                                  ),
                            color: inCart ? AppColors.success : null,
                            borderRadius: BorderRadius.circular(10),
                            boxShadow: [
                              BoxShadow(
                                color: (inCart
                                        ? AppColors.success
                                        : AppColors.primary)
                                    .withValues(alpha: 0.28),
                                blurRadius: 8,
                                offset: const Offset(0, 3),
                              ),
                            ],
                          ),
                          child: Icon(
                            inCart
                                ? Icons.check_rounded
                                : Icons.shopping_cart_outlined,
                            color: Colors.white,
                            size: 16,
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ProductThumbnail extends StatelessWidget {
  const _ProductThumbnail({required this.imageUrl});

  final String? imageUrl;

  @override
  Widget build(BuildContext context) {
    if (imageUrl == null || imageUrl!.trim().isEmpty) {
      return const Center(
        child: Icon(
          Icons.image_not_supported_outlined,
          color: AppColors.textTertiary,
          size: 32,
        ),
      );
    }

    return CachedNetworkImage(
      imageUrl: imageUrl!,
      fit: BoxFit.contain,
      placeholder: (context, _) => const Center(
        child: Icon(
          Icons.image_outlined,
          color: AppColors.textTertiary,
          size: 28,
        ),
      ),
      errorWidget: (context, _, _) => const Center(
        child: Icon(
          Icons.broken_image_outlined,
          color: AppColors.textTertiary,
          size: 28,
        ),
      ),
    );
  }
}
