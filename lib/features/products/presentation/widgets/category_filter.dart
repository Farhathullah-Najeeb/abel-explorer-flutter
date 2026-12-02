import 'package:flutter/material.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../domain/entities/product.dart';

class CategoryFilter extends StatelessWidget {
  const CategoryFilter({
    super.key,
    required this.categories,
    required this.selectedCategory,
    required this.onSelected,
    this.isLoading = false,
  });

  final List<ProductCategory> categories;
  final String? selectedCategory;
  final ValueChanged<String?> onSelected;
  final bool isLoading;

  static IconData iconForCategory(String slug) {
    final s = slug.toLowerCase();
    if (s.contains('smartphone') || s.contains('mobile')) {
      return Icons.smartphone_rounded;
    }
    if (s.contains('laptop')) return Icons.laptop_mac_rounded;
    if (s.contains('tablet')) return Icons.tablet_mac_rounded;
    if (s.contains('fragrance')) return Icons.spa_outlined;
    if (s.contains('skin') || s.contains('beauty')) {
      return Icons.face_retouching_natural_outlined;
    }
    if (s.contains('furniture')) return Icons.chair_outlined;
    if (s.contains('grocer')) return Icons.shopping_basket_outlined;
    if (s.contains('home') || s.contains('kitchen')) {
      return Icons.weekend_outlined;
    }
    if (s.contains('shirt') || s.contains('top') || s.contains('dress')) {
      return Icons.checkroom_outlined;
    }
    if (s.contains('shoe')) return Icons.ice_skating_outlined;
    if (s.contains('watch')) return Icons.watch_outlined;
    if (s.contains('bag')) return Icons.work_outline_rounded;
    if (s.contains('jewel')) return Icons.diamond_outlined;
    if (s.contains('sunglass')) return Icons.visibility_outlined;
    if (s.contains('sport')) return Icons.sports_basketball_outlined;
    if (s.contains('vehicle') || s.contains('motorcycle')) {
      return Icons.directions_car_outlined;
    }
    return Icons.category_outlined;
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading && categories.isEmpty) {
      return SizedBox(
        height: 74,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
          itemCount: 5,
          separatorBuilder: (_, _) => const SizedBox(width: AppSpacing.sm),
          itemBuilder: (_, _) => Container(
            width: 80,
            decoration: BoxDecoration(
              color: AppColors.shimmerBase,
              borderRadius: BorderRadius.circular(14),
            ),
          ),
        ),
      );
    }

    return SizedBox(
      height: 74,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
        itemCount: categories.length + 1,
        separatorBuilder: (_, _) => const SizedBox(width: AppSpacing.sm),
        itemBuilder: (context, index) {
          if (index == 0) {
            return _CategoryTile(
              label: 'All',
              icon: Icons.grid_view_rounded,
              isSelected: selectedCategory == null,
              onTap: () => onSelected(null),
            );
          }

          final category = categories[index - 1];
          return _CategoryTile(
            label: category.name,
            icon: iconForCategory(category.slug),
            isSelected: selectedCategory == category.slug,
            onTap: () => onSelected(category.slug),
          );
        },
      ),
    );
  }
}

class _CategoryTile extends StatelessWidget {
  const _CategoryTile({
    required this.label,
    required this.icon,
    required this.isSelected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOutCubic,
          width: 78,
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.sm,
            vertical: AppSpacing.sm,
          ),
          decoration: BoxDecoration(
            gradient: isSelected ? AppColors.categoryActiveGradient : null,
            color: isSelected ? null : AppColors.surface,
            borderRadius: BorderRadius.circular(16),
            border: isSelected ? null : Border.all(color: AppColors.border),
            boxShadow: isSelected
                ? [
                    BoxShadow(
                      color: AppColors.primary.withValues(alpha: 0.28),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ]
                : AppElevation.subtle,
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 22,
                color: isSelected ? Colors.white : AppColors.textPrimary,
              ),
              const SizedBox(height: 6),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: textTheme.labelSmall?.copyWith(
                  color: isSelected ? Colors.white : AppColors.textPrimary,
                  fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
