import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/widgets/app_empty_widget.dart';
import '../../../../core/widgets/app_error_widget.dart';
import '../../../../core/widgets/app_loader.dart';
import '../providers/product_providers.dart';
import '../widgets/category_filter.dart';

enum _CategoryDepartment {
  all('All'),
  tech('Tech'),
  home('Home'),
  fashion('Fashion'),
  beauty('Beauty');

  const _CategoryDepartment(this.label);

  final String label;

  bool matches(String slug) {
    final s = slug.toLowerCase();
    switch (this) {
      case _CategoryDepartment.all:
        return true;
      case _CategoryDepartment.tech:
        return s.contains('smartphone') ||
            s.contains('laptop') ||
            s.contains('tablet') ||
            s.contains('mobile');
      case _CategoryDepartment.home:
        return s.contains('furniture') ||
            s.contains('home') ||
            s.contains('kitchen') ||
            s.contains('grocer');
      case _CategoryDepartment.fashion:
        return s.contains('shirt') ||
            s.contains('shoe') ||
            s.contains('dress') ||
            s.contains('watch') ||
            s.contains('bag') ||
            s.contains('jewel') ||
            s.contains('sunglass') ||
            s.contains('top');
      case _CategoryDepartment.beauty:
        return s.contains('beauty') ||
            s.contains('fragrance') ||
            s.contains('skin');
    }
  }
}

class CategoriesScreen extends ConsumerStatefulWidget {
  const CategoriesScreen({super.key});

  @override
  ConsumerState<CategoriesScreen> createState() => _CategoriesScreenState();
}

class _CategoriesScreenState extends ConsumerState<CategoriesScreen> {
  late final TextEditingController _searchController;
  String _query = '';
  _CategoryDepartment _selectedDepartment = _CategoryDepartment.all;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _selectCategory(String? slug) {
    ref.read(productListProvider.notifier).selectCategory(slug);
    ref.read(activeNavTabProvider.notifier).state = 0;
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/');
    }
  }

  @override
  Widget build(BuildContext context) {
    final categoriesAsync = ref.watch(categoriesProvider);
    final productsState = ref.watch(productListProvider).valueOrNull;
    final activeCategory = productsState?.selectedCategory;
    final totalProducts = productsState?.total ?? 0;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: Column(
          children: [
            _CategoriesHeroHeader(
              searchController: _searchController,
              onBackTap: () {
                if (context.canPop()) {
                  context.pop();
                } else {
                  context.go('/');
                }
              },
              onSearchChanged: (value) => setState(() => _query = value),
              onClearSearch: () {
                _searchController.clear();
                setState(() => _query = '');
              },
            ),
            Expanded(
              child: categoriesAsync.when(
                loading: () => const _CategoriesSkeletonGrid(),
                error: (error, _) {
                  final message = error is Failure
                      ? error.message
                      : 'Unable to load categories.';
                  return AppErrorWidget(
                    title: 'Could not load categories',
                    message: message,
                    onRetry: () => ref.invalidate(categoriesProvider),
                  );
                },
                data: (categories) {
                  final availableDepartments = _CategoryDepartment.values
                      .where(
                        (dept) =>
                            dept == _CategoryDepartment.all ||
                            categories.any((c) => dept.matches(c.slug)),
                      )
                      .toList();

                  final filtered = categories.where((cat) {
                    final matchesDept = _selectedDepartment.matches(cat.slug);
                    final trimmed = _query.trim().toLowerCase();
                    final matchesQuery = trimmed.isEmpty ||
                        cat.name.toLowerCase().contains(trimmed) ||
                        cat.slug.toLowerCase().contains(trimmed);
                    return matchesDept && matchesQuery;
                  }).toList();

                  final showAllCard =
                      _selectedDepartment == _CategoryDepartment.all &&
                          _query.trim().isEmpty;

                  return Column(
                    children: [
                      if (availableDepartments.length > 1)
                        _DepartmentChipsRow(
                          departments: availableDepartments,
                          selected: _selectedDepartment,
                          totalCategoriesCount: categories.length,
                          onSelected: (dept) =>
                              setState(() => _selectedDepartment = dept),
                        ),
                      Expanded(
                        child: filtered.isEmpty && !showAllCard
                            ? AppEmptyWidget(
                                icon: Icons.search_off_rounded,
                                title: 'No matching categories',
                                message:
                                    'No categories matched “${_query.trim()}”.',
                                actionLabel: 'Clear Search',
                                onAction: () {
                                  _searchController.clear();
                                  setState(() {
                                    _query = '';
                                    _selectedDepartment =
                                        _CategoryDepartment.all;
                                  });
                                },
                              )
                            : GridView.builder(
                                padding: const EdgeInsets.fromLTRB(
                                  AppSpacing.lg,
                                  AppSpacing.sm,
                                  AppSpacing.lg,
                                  AppSpacing.xxl,
                                ),
                                gridDelegate:
                                    const SliverGridDelegateWithFixedCrossAxisCount(
                                  crossAxisCount: 2,
                                  crossAxisSpacing: AppSpacing.md,
                                  mainAxisSpacing: AppSpacing.md,
                                  childAspectRatio: 1.32,
                                ),
                                itemCount:
                                    filtered.length + (showAllCard ? 1 : 0),
                                itemBuilder: (context, index) {
                                  if (showAllCard && index == 0) {
                                    return _CategoryGridCard(
                                      title: 'All Products',
                                      subtitle: totalProducts > 0
                                          ? '$totalProducts items'
                                          : null,
                                      icon: Icons.grid_view_rounded,
                                      isSelected: activeCategory == null,
                                      onTap: () => _selectCategory(null),
                                    );
                                  }
                                  final cat = filtered[
                                      showAllCard ? index - 1 : index];
                                  return _CategoryGridCard(
                                    title: cat.name,
                                    icon: CategoryFilter.iconForCategory(
                                      cat.slug,
                                    ),
                                    isSelected: activeCategory == cat.slug,
                                    onTap: () => _selectCategory(cat.slug),
                                  );
                                },
                              ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CategoriesHeroHeader extends StatelessWidget {
  const _CategoriesHeroHeader({
    required this.searchController,
    required this.onBackTap,
    required this.onSearchChanged,
    required this.onClearSearch,
  });

  final TextEditingController searchController;
  final VoidCallback onBackTap;
  final ValueChanged<String> onSearchChanged;
  final VoidCallback onClearSearch;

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
                stops: const [0.0, 0.72, 1.0],
                colors: [
                  AppColors.deepPurple.withValues(alpha: 0.4),
                  AppColors.deepPurple.withValues(alpha: 0.25),
                  AppColors.background,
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
              AppSpacing.md,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Material(
                  color: Colors.black.withValues(alpha: 0.28),
                  shape: const CircleBorder(),
                  child: InkWell(
                    onTap: onBackTap,
                    customBorder: const CircleBorder(),
                    child: Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.22),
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
                const SizedBox(height: AppSpacing.md),
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Explore Categories',
                            style: textTheme.headlineSmall?.copyWith(
                              color: Colors.white,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Discover products by department',
                            style: textTheme.bodySmall?.copyWith(
                              color: Colors.white.withValues(alpha: 0.85),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [
                            AppColors.primaryLight,
                            AppColors.primary,
                          ],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(14),
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.primary.withValues(alpha: 0.35),
                            blurRadius: 14,
                            offset: const Offset(0, 6),
                          ),
                        ],
                      ),
                      child: const Icon(
                        Icons.shopping_bag_rounded,
                        color: Colors.white,
                        size: 26,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                ValueListenableBuilder<TextEditingValue>(
                  valueListenable: searchController,
                  builder: (context, value, _) {
                    return TextField(
                      controller: searchController,
                      onChanged: onSearchChanged,
                      decoration: InputDecoration(
                        filled: true,
                        fillColor: AppColors.surface,
                        hintText: 'Search categories...',
                        prefixIcon: const Icon(
                          Icons.search_rounded,
                          color: AppColors.textSecondary,
                          size: 20,
                        ),
                        suffixIcon: value.text.isNotEmpty
                            ? IconButton(
                                tooltip: 'Clear search',
                                onPressed: onClearSearch,
                                icon: const Icon(
                                  Icons.close_rounded,
                                  color: AppColors.textSecondary,
                                  size: 18,
                                ),
                              )
                            : null,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(AppRadius.pill),
                          borderSide: BorderSide.none,
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(AppRadius.pill),
                          borderSide: BorderSide.none,
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(AppRadius.pill),
                          borderSide: const BorderSide(
                            color: AppColors.primaryLight,
                            width: 1.5,
                          ),
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.lg,
                          vertical: AppSpacing.md,
                        ),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _DepartmentChipsRow extends StatelessWidget {
  const _DepartmentChipsRow({
    required this.departments,
    required this.selected,
    required this.totalCategoriesCount,
    required this.onSelected,
  });

  final List<_CategoryDepartment> departments;
  final _CategoryDepartment selected;
  final int totalCategoriesCount;
  final ValueChanged<_CategoryDepartment> onSelected;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 46,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: 4,
        ),
        itemCount: departments.length,
        separatorBuilder: (_, _) => const SizedBox(width: AppSpacing.sm),
        itemBuilder: (context, index) {
          final dept = departments[index];
          final isSelected = dept == selected;
          final label = dept == _CategoryDepartment.all
              ? 'All ($totalCategoriesCount)'
              : dept.label;

          return Material(
            color: isSelected ? AppColors.primary : AppColors.surface,
            borderRadius: BorderRadius.circular(AppRadius.pill),
            child: InkWell(
              onTap: () => onSelected(dept),
              borderRadius: BorderRadius.circular(AppRadius.pill),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                  border: Border.all(
                    color: isSelected ? AppColors.primary : AppColors.border,
                  ),
                ),
                alignment: Alignment.center,
                child: Text(
                  label,
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        color:
                            isSelected ? Colors.white : AppColors.textPrimary,
                        fontWeight:
                            isSelected ? FontWeight.w700 : FontWeight.w500,
                      ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _CategoryGridCard extends StatelessWidget {
  const _CategoryGridCard({
    required this.title,
    required this.icon,
    required this.isSelected,
    required this.onTap,
    this.subtitle,
  });

  final String title;
  final String? subtitle;
  final IconData icon;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Material(
      color: AppColors.surface,
      borderRadius: AppRadius.card,
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadius.card,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: AppRadius.card,
            border: Border.all(
              color: isSelected ? AppColors.primary : AppColors.border,
              width: isSelected ? 1.6 : 1,
            ),
            boxShadow: AppElevation.subtle,
          ),
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Stack(
            children: [
              if (isSelected)
                const Positioned(
                  top: 0,
                  right: 0,
                  child: Icon(
                    Icons.check_circle_rounded,
                    color: AppColors.primary,
                    size: 20,
                  ),
                ),
              Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: AppColors.lavenderSurface,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Icon(
                        icon,
                        color: AppColors.primary,
                        size: 24,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    if (subtitle != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        subtitle!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.bodySmall?.copyWith(
                          color: AppColors.textSecondary,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CategoriesSkeletonGrid extends StatelessWidget {
  const _CategoriesSkeletonGrid();

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      padding: const EdgeInsets.all(AppSpacing.lg),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: AppSpacing.md,
        mainAxisSpacing: AppSpacing.md,
        childAspectRatio: 1.32,
      ),
      itemCount: 6,
      itemBuilder: (_, _) => Container(
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: AppRadius.card,
          border: Border.all(color: AppColors.border),
        ),
        padding: const EdgeInsets.all(AppSpacing.md),
        child: const Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            ShimmerBox(width: 48, height: 48),
            SizedBox(height: AppSpacing.sm),
            ShimmerBox(width: 84, height: 14),
          ],
        ),
      ),
    );
  }
}
