import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../core/widgets/app_error_widget.dart';
import '../../features/products/presentation/screens/cart_screen.dart';
import '../../features/products/presentation/screens/categories_screen.dart';
import '../../features/products/presentation/screens/product_details_screen.dart';
import '../../features/products/presentation/screens/product_list_screen.dart';
import '../../features/products/presentation/screens/splash_screen.dart';

abstract final class AppRoutes {
  static const String splash = '/splash';
  static const String products = '/';
  static const String categories = '/categories';
  static const String cart = '/cart';
  static const String productDetails = '/products/:id';
}

final GoRouter appRouter = GoRouter(
  initialLocation: AppRoutes.splash,
  routes: [
    GoRoute(
      path: AppRoutes.splash,
      name: 'splash',
      builder: (context, state) => const SplashScreen(),
    ),
    GoRoute(
      path: AppRoutes.products,
      name: 'products',
      builder: (context, state) => const ProductListScreen(),
    ),
    GoRoute(
      path: AppRoutes.categories,
      name: 'categories',
      builder: (context, state) => const CategoriesScreen(),
    ),
    GoRoute(
      path: AppRoutes.cart,
      name: 'cart',
      builder: (context, state) => const CartScreen(),
    ),
    GoRoute(
      path: AppRoutes.productDetails,
      name: 'product-details',
      builder: (context, state) {
        final rawId = state.pathParameters['id'];
        final productId = int.tryParse(rawId ?? '');
        if (productId == null || productId <= 0) {
          return Scaffold(
            appBar: AppBar(title: const Text('Product Details')),
            body: AppErrorWidget(
              title: 'Invalid Product',
              message: 'The requested product ID is not valid.',
              icon: Icons.error_outline_rounded,
              onRetry: () => context.go(AppRoutes.products),
            ),
          );
        }
        return ProductDetailsScreen(productId: productId);
      },
    ),
  ],
  errorBuilder: (context, state) => Scaffold(
    appBar: AppBar(title: const Text('Page Not Found')),
    body: AppErrorWidget(
      title: 'Page Not Found',
      message: 'The page you requested could not be found.',
      icon: Icons.explore_off_outlined,
      onRetry: () => context.go(AppRoutes.products),
    ),
  ),
);
