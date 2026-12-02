import 'package:flutter/material.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../core/utils/formatters.dart';

class ProductPrice extends StatelessWidget {
  const ProductPrice({
    super.key,
    required this.price,
    this.discountPercentage = 0,
    this.large = false,
  });

  final double price;
  final double discountPercentage;
  final bool large;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final originalPrice = Formatters.calculateOriginalPrice(
      price: price,
      discountPercentage: discountPercentage,
    );

    final currentPriceStyle = large
        ? textTheme.headlineSmall?.copyWith(
            color: AppColors.textPrimary,
            fontWeight: FontWeight.w800,
          )
        : textTheme.titleMedium?.copyWith(
            color: AppColors.textPrimary,
            fontWeight: FontWeight.w700,
          );

    final originalPriceStyle =
        (large ? textTheme.bodyLarge : textTheme.bodySmall)?.copyWith(
      color: AppColors.textTertiary,
      decoration: TextDecoration.lineThrough,
      decorationColor: AppColors.textTertiary,
    );

    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: AppSpacing.sm,
      runSpacing: AppSpacing.xs,
      children: [
        Text(
          Formatters.formatPrice(price),
          style: currentPriceStyle,
        ),
        if (originalPrice != null)
          Text(
            Formatters.formatPrice(originalPrice),
            style: originalPriceStyle,
          ),
        if (large && discountPercentage >= 1)
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.sm,
              vertical: 4,
            ),
            decoration: BoxDecoration(
              color: AppColors.errorLight,
              borderRadius: AppRadius.badge,
            ),
            child: Text(
              'Save ${discountPercentage.round()}%',
              style: textTheme.labelSmall?.copyWith(
                color: AppColors.error,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
      ],
    );
  }
}
