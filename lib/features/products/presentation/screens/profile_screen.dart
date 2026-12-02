import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../providers/product_providers.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({
    super.key,
    required this.onOpenBag,
    required this.onOpenSaved,
    required this.onOpenCategories,
    required this.onOpenDeals,
    required this.onRefreshStorefront,
  });

  final VoidCallback onOpenBag;
  final VoidCallback onOpenSaved;
  final VoidCallback onOpenCategories;
  final VoidCallback onOpenDeals;
  final VoidCallback onRefreshStorefront;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textTheme = Theme.of(context).textTheme;
    final savedCount = ref.watch(savedProductsProvider).length;
    final cartCount = ref.watch(cartTotalCountProvider);
    final isFromCache =
        ref.watch(productListProvider).valueOrNull?.isFromCache ?? false;
    final connectivityOnline =
        ref.watch(connectivityStatusProvider).valueOrNull ?? true;
    final isOnline = connectivityOnline && !isFromCache;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Stack(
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
                        AppColors.deepPurple.withValues(alpha: 0.65),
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
                    AppSpacing.md,
                    AppSpacing.lg,
                    AppSpacing.lg,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          RichText(
                            text: TextSpan(
                              style: textTheme.titleLarge?.copyWith(
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                              ),
                              children: const [
                                TextSpan(text: 'Abel '),
                                TextSpan(
                                  text: 'Explorer',
                                  style: TextStyle(color: Color(0xFFC084FC)),
                                ),
                              ],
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
                      const SizedBox(height: AppSpacing.md),
                      _MemberCard(isOnline: isOnline),
                    ],
                  ),
                ),
              ),
            ],
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.xs,
                AppSpacing.lg,
                112,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: ProfileStatCard(
                          icon: Icons.favorite_outline_rounded,
                          label: 'Saved Wishlist',
                          value: '$savedCount',
                          onTap: onOpenSaved,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: ProfileStatCard(
                          icon: Icons.shopping_bag_outlined,
                          label: 'My Bag',
                          value: '$cartCount',
                          onTap: onOpenBag,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  Text(
                    'My Shopping',
                    style: textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  _GroupedCard(
                    children: [
                      ProfileNavTile(
                        icon: Icons.shopping_bag_outlined,
                        title: 'My Bag',
                        subtitle: cartCount == 0
                            ? 'No items in your bag'
                            : '$cartCount ${cartCount == 1 ? 'item' : 'items'} in your bag',
                        onTap: onOpenBag,
                      ),
                      const Divider(),
                      ProfileNavTile(
                        icon: Icons.favorite_border_rounded,
                        title: 'Saved Wishlist',
                        subtitle: savedCount == 0
                            ? 'Save items you love'
                            : '$savedCount saved ${savedCount == 1 ? 'product' : 'products'}',
                        onTap: onOpenSaved,
                      ),
                      const Divider(),
                      ProfileNavTile(
                        icon: Icons.grid_view_rounded,
                        title: 'Browse Categories',
                        subtitle: 'Explore collections by department',
                        onTap: onOpenCategories,
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  Text(
                    'Store & Preferences',
                    style: textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  _GroupedCard(
                    children: [
                      ProfileNavTile(
                        icon: Icons.local_offer_outlined,
                        title: 'Offers & Deals',
                        subtitle: 'View top discounted products',
                        onTap: onOpenDeals,
                      ),
                      const Divider(),
                      ProfileNavTile(
                        icon: Icons.refresh_rounded,
                        title: 'Refresh Storefront',
                        subtitle: 'Check for new arrivals & prices',
                        onTap: onRefreshStorefront,
                      ),
                      const Divider(),
                      ProfileNavTile(
                        icon: Icons.info_outline_rounded,
                        title: 'About Abel Explorer',
                        subtitle: 'Version 1.0.0',
                        onTap: () {
                          showAboutDialog(
                            context: context,
                            applicationName: 'Abel Explorer',
                            applicationVersion: '1.0.0',
                            applicationLegalese:
                                '© 2026 Abel Techsoft Pvt. Ltd.',
                          );
                        },
                      ),
                    ],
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

class _MemberCard extends StatelessWidget {
  const _MemberCard({required this.isOnline});

  final bool isOnline;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.surface.withValues(alpha: 0.96),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
        boxShadow: AppElevation.card,
      ),
      child: Row(
        children: [
          Container(
            width: 58,
            height: 58,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              boxShadow: [
                BoxShadow(
                  color: AppColors.primary.withValues(alpha: 0.25),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(18),
              child: Image.asset(
                'assets/images/app_logo.png',
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => Container(
                  decoration: const BoxDecoration(
                    gradient: AppColors.primaryGradient,
                  ),
                  child: const Icon(
                    Icons.person_rounded,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.lg),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Welcome, Shopper',
                  style: textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Abel Explorer Member',
                  style: textTheme.bodySmall?.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 6),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: isOnline
                        ? AppColors.successLight
                        : AppColors.warningLight,
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 6,
                        height: 6,
                        decoration: BoxDecoration(
                          color: isOnline
                              ? AppColors.success
                              : const Color(0xFFB45309),
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 5),
                      Text(
                        isOnline ? 'Online' : 'Offline Mode',
                        style: textTheme.labelSmall?.copyWith(
                          color: isOnline
                              ? AppColors.success
                              : const Color(0xFFB45309),
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class ProfileStatCard extends StatelessWidget {
  const ProfileStatCard({
    super.key,
    required this.icon,
    required this.label,
    required this.value,
    this.onTap,
  });

  final IconData icon;
  final String label;
  final String value;
  final VoidCallback? onTap;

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
          padding: const EdgeInsets.all(AppSpacing.md + 2),
          decoration: BoxDecoration(
            borderRadius: AppRadius.card,
            border: Border.all(color: AppColors.border),
            boxShadow: AppElevation.subtle,
          ),
          child: Row(
            children: [
              _ProfileIconPill(icon: icon),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      value,
                      style: textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.bodySmall?.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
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

class ProfileNavTile extends StatelessWidget {
  const ProfileNavTile({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: _ProfileIconPill(icon: icon),
      title: Text(
        title,
        style: Theme.of(context)
            .textTheme
            .titleSmall
            ?.copyWith(fontWeight: FontWeight.w600),
      ),
      subtitle: Text(subtitle),
      trailing: const Icon(
        Icons.chevron_right_rounded,
        color: AppColors.textSecondary,
      ),
      onTap: onTap,
    );
  }
}

class _GroupedCard extends StatelessWidget {
  const _GroupedCard({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppRadius.card,
        border: Border.all(color: AppColors.border),
        boxShadow: AppElevation.subtle,
      ),
      child: Column(children: children),
    );
  }
}

class _ProfileIconPill extends StatelessWidget {
  const _ProfileIconPill({required this.icon});

  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 38,
      height: 38,
      decoration: BoxDecoration(
        color: AppColors.lavenderSurface,
        borderRadius: BorderRadius.circular(11),
      ),
      child: Icon(icon, color: AppColors.primary, size: 20),
    );
  }
}
