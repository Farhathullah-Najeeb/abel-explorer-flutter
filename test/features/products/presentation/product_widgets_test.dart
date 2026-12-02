import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:product_explorer/app/theme/app_theme.dart';
import 'package:product_explorer/core/error/failures.dart';
import 'package:product_explorer/core/widgets/app_empty_widget.dart';
import 'package:product_explorer/core/widgets/app_error_widget.dart';
import 'package:product_explorer/core/widgets/app_loader.dart';
import 'package:product_explorer/features/products/domain/entities/product.dart';
import 'package:product_explorer/features/products/domain/repositories/product_repository.dart';
import 'package:product_explorer/features/products/presentation/providers/product_providers.dart';
import 'package:product_explorer/features/products/presentation/screens/product_details_screen.dart';
import 'package:product_explorer/features/products/presentation/screens/product_list_screen.dart';
import 'package:product_explorer/features/products/presentation/screens/splash_screen.dart';
import 'package:product_explorer/features/products/presentation/widgets/product_card.dart';
import '../../../helpers/test_fixtures.dart';

class MockProductRepository extends Mock implements ProductRepository {}

void main() {
  late MockProductRepository mockRepository;

  setUpAll(() {
    registerFallbackValue(ProductSortOption.defaultSort);
  });

  setUp(() {
    mockRepository = MockProductRepository();
  });

  Widget wrapWithApp(Widget child) {
    return ProviderScope(
      overrides: [
        productRepositoryProvider.overrideWithValue(mockRepository),
        connectivityStatusProvider.overrideWith((ref) => Stream.value(true)),
      ],
      child: MaterialApp(
        theme: AppTheme.light,
        home: child,
      ),
    );
  }

  group('ProductCard widget', () {
    testWidgets('renders title, category, price, discount badge, and rating',
        (tester) async {
      var tapped = false;
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            theme: AppTheme.light,
            home: Scaffold(
              body: SizedBox(
                width: 200,
                height: 280,
                child: ProductCard(
                  product: TestFixtures.sampleProduct,
                  onTap: () => tapped = true,
                ),
              ),
            ),
          ),
        ),
      );

      expect(find.text('Essence Mascara Lash Princess'), findsOneWidget);
      expect(find.text('Beauty'), findsOneWidget);
      expect(find.text('\$9.99'), findsOneWidget);
      expect(find.text('10% OFF'), findsOneWidget);
      expect(find.text('4.6'), findsOneWidget);

      await tester.tap(find.byType(ProductCard));
      expect(tapped, isTrue);
    });
  });

  group('ProductListScreen states', () {
    testWidgets('shows skeleton loading state while fetching products',
        (tester) async {
      final completer = Completer<PaginatedProducts>();
      when(
        () => mockRepository.getProducts(
          limit: any(named: 'limit'),
          skip: any(named: 'skip'),
          category: any(named: 'category'),
          searchQuery: any(named: 'searchQuery'),
          sortOption: any(named: 'sortOption'),
        ),
      ).thenAnswer((_) => completer.future);
      when(() => mockRepository.getCategories())
          .thenAnswer((_) async => TestFixtures.sampleCategories);

      await tester.pumpWidget(wrapWithApp(const ProductListScreen()));
      await tester.pump();

      expect(find.byType(ProductCardSkeleton), findsWidgets);

      completer.complete(
        PaginatedProducts(
          products: [TestFixtures.sampleProduct],
          total: 1,
          skip: 0,
          limit: 10,
        ),
      );
      await tester.pumpAndSettle();
    });

    testWidgets('shows error state and triggers retry on button tap',
        (tester) async {
      var callCount = 0;
      when(
        () => mockRepository.getProducts(
          limit: any(named: 'limit'),
          skip: any(named: 'skip'),
          category: any(named: 'category'),
          searchQuery: any(named: 'searchQuery'),
          sortOption: any(named: 'sortOption'),
        ),
      ).thenAnswer((_) async {
        callCount++;
        if (callCount == 1) {
          throw const NetworkFailure();
        }
        return PaginatedProducts(
          products: [TestFixtures.sampleProduct],
          total: 1,
          skip: 0,
          limit: 10,
        );
      });
      when(() => mockRepository.getCategories())
          .thenAnswer((_) async => TestFixtures.sampleCategories);

      await tester.pumpWidget(wrapWithApp(const ProductListScreen()));
      await tester.pumpAndSettle();

      expect(find.byType(AppErrorWidget), findsOneWidget);
      expect(find.text('Try Again'), findsOneWidget);

      await tester.tap(find.text('Try Again'));
      await tester.pumpAndSettle();

      expect(find.text('Essence Mascara Lash Princess'), findsOneWidget);
    });

    testWidgets('shows empty state when product list is empty', (tester) async {
      when(
        () => mockRepository.getProducts(
          limit: any(named: 'limit'),
          skip: any(named: 'skip'),
          category: any(named: 'category'),
          searchQuery: any(named: 'searchQuery'),
          sortOption: any(named: 'sortOption'),
        ),
      ).thenAnswer(
        (_) async => const PaginatedProducts(
          products: [],
          total: 0,
          skip: 0,
          limit: 10,
        ),
      );
      when(() => mockRepository.getCategories())
          .thenAnswer((_) async => TestFixtures.sampleCategories);

      await tester.pumpWidget(wrapWithApp(const ProductListScreen()));
      await tester.pumpAndSettle();

      expect(find.byType(AppEmptyWidget), findsOneWidget);
      expect(find.text('No products available'), findsOneWidget);
    });
  });

  group('ProductDetailsScreen', () {
    testWidgets('renders product details, specifications, and reviews',
        (tester) async {
      when(() => mockRepository.getProductDetails(1)).thenAnswer(
        (_) async => (product: TestFixtures.sampleProduct, isFromCache: false),
      );

      await tester.pumpWidget(
        wrapWithApp(const ProductDetailsScreen(productId: 1)),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.text('Essence Mascara Lash Princess'), findsOneWidget);
      expect(find.text('by Essence'), findsOneWidget);
      expect(find.text('\$9.99'), findsWidgets);
      expect(find.text('10% OFF'), findsWidgets);
      expect(find.text('Description'), findsOneWidget);
      expect(find.text('Specifications'), findsOneWidget);
      expect(find.text('Reviews (2)'), findsOneWidget);
      expect(find.text('Add to Cart'), findsOneWidget);
      expect(find.text('Buy Now'), findsOneWidget);

      await tester.ensureVisible(find.text('Reviews (2)'));
      await tester.tap(find.text('Reviews (2)'));
      await tester.pump(const Duration(milliseconds: 250));
      expect(find.text('Liam Garcia'), findsOneWidget);
    });
  });

  group('SplashScreen', () {
    testWidgets('renders branding and Abel Techsoft attribution',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: const SplashScreen(),
        ),
      );
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('Curated Product Discovery'), findsOneWidget);
      expect(find.text('Powered by Abel Techsoft Pvt. Ltd.'), findsOneWidget);
    });
  });
}
