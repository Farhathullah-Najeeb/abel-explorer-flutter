import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:product_explorer/app/theme/app_theme.dart';
import 'package:product_explorer/core/error/failures.dart';
import 'package:product_explorer/core/storage/local_storage_service.dart';
import 'package:product_explorer/core/widgets/app_error_widget.dart';
import 'package:product_explorer/core/widgets/app_empty_widget.dart';
import 'package:product_explorer/features/products/domain/entities/product.dart';
import 'package:product_explorer/features/products/domain/repositories/product_repository.dart';
import 'package:product_explorer/features/products/presentation/providers/product_providers.dart';
import 'package:product_explorer/features/products/presentation/screens/cart_screen.dart';
import 'package:product_explorer/features/products/presentation/screens/categories_screen.dart';
import 'package:product_explorer/features/products/presentation/screens/profile_screen.dart';
import '../../../helpers/test_fixtures.dart';

class _MockProductRepository extends Mock implements ProductRepository {}

class _InMemoryStorageService extends LocalStorageService {
  final Map<String, Map<String, dynamic>> _store = {};

  @override
  Future<void> init() async {}

  @override
  Future<void> putJson(
    String key,
    Map<String, dynamic> value, {
    bool isMetadata = false,
  }) async {
    _store[key] = jsonDecode(jsonEncode(value)) as Map<String, dynamic>;
  }

  @override
  Map<String, dynamic>? getJson(String key, {bool isMetadata = false}) {
    return _store[key];
  }
}

void main() {
  late _MockProductRepository mockRepository;

  setUpAll(() {
    registerFallbackValue(ProductSortOption.defaultSort);
  });

  setUp(() {
    mockRepository = _MockProductRepository();
    when(
      () => mockRepository.getProducts(
        limit: any(named: 'limit'),
        skip: any(named: 'skip'),
        category: any(named: 'category'),
        searchQuery: any(named: 'searchQuery'),
        sortOption: any(named: 'sortOption'),
      ),
    ).thenAnswer(
      (_) async => PaginatedProducts(
        products: [TestFixtures.sampleProduct],
        total: 10,
        skip: 0,
        limit: 10,
      ),
    );
    when(() => mockRepository.getCategories())
        .thenAnswer((_) async => TestFixtures.sampleCategories);
  });

  Widget wrap(
    Widget child, {
    LocalStorageService? storage,
    bool isOnline = true,
  }) {
    return ProviderScope(
      overrides: [
        productRepositoryProvider.overrideWithValue(mockRepository),
        localStorageServiceProvider
            .overrideWithValue(storage ?? _InMemoryStorageService()),
        connectivityStatusProvider.overrideWith((_) => Stream.value(isOnline)),
      ],
      child: MaterialApp(
        theme: AppTheme.light,
        home: child,
      ),
    );
  }

  group('CategoriesScreen', () {
    testWidgets('renders categories and filters via search', (tester) async {
      await tester.pumpWidget(wrap(const CategoriesScreen()));
      await tester.pumpAndSettle();

      expect(find.text('Explore Categories'), findsOneWidget);
      expect(find.text('All Products'), findsOneWidget);
      expect(find.text('Beauty'), findsWidgets);

      await tester.scrollUntilVisible(
        find.text('Smartphones'),
        150,
        scrollable: find.descendant(
          of: find.byType(GridView),
          matching: find.byType(Scrollable),
        ),
      );
      expect(find.text('Fragrances'), findsOneWidget);
      expect(find.text('Smartphones'), findsOneWidget);

      await tester.enterText(find.byType(TextField), 'smart');
      await tester.pumpAndSettle();

      expect(find.text('Smartphones'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(GridView),
          matching: find.text('Beauty'),
        ),
        findsNothing,
      );
    });

    testWidgets('shows loading and error states with retry', (tester) async {
      final completer = Completer<List<ProductCategory>>();
      when(() => mockRepository.getCategories())
          .thenAnswer((_) => completer.future);

      await tester.pumpWidget(wrap(const CategoriesScreen()));
      await tester.pump();
      expect(find.byType(GridView), findsOneWidget);

      completer.completeError(const NetworkFailure());
      await tester.pumpAndSettle();

      expect(find.byType(AppErrorWidget), findsOneWidget);
      expect(find.text('Try Again'), findsOneWidget);
    });
  });

  group('ProfileScreen', () {
    testWidgets('displays wishlist and cart counts and triggers actions',
        (tester) async {
      final storage = _InMemoryStorageService();
      var openedBag = false;
      var openedSaved = false;
      var openedCategories = false;
      var refreshed = false;

      final container = ProviderContainer(
        overrides: [
          productRepositoryProvider.overrideWithValue(mockRepository),
          localStorageServiceProvider.overrideWithValue(storage),
          connectivityStatusProvider.overrideWith((_) => Stream.value(true)),
        ],
      );
      addTearDown(container.dispose);

      container.read(savedProductsProvider.notifier).toggle(
            TestFixtures.sampleProduct,
          );
      container.read(cartProvider.notifier).add(
            TestFixtures.sampleProduct,
            quantity: 2,
          );

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            theme: AppTheme.light,
            home: Scaffold(
              body: ProfileScreen(
                onOpenBag: () => openedBag = true,
                onOpenSaved: () => openedSaved = true,
                onOpenCategories: () => openedCategories = true,
                onOpenDeals: () {},
                onRefreshStorefront: () => refreshed = true,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Welcome, Shopper'), findsOneWidget);
      expect(find.text('Online'), findsOneWidget);
      expect(find.text('1'), findsOneWidget);
      expect(find.text('2'), findsOneWidget);
      expect(find.text('2 items in your bag'), findsOneWidget);

      await tester.tap(find.text('My Bag').last);
      expect(openedBag, isTrue);

      await tester.tap(find.text('Saved Wishlist').last);
      expect(openedSaved, isTrue);

      await tester.tap(find.text('Browse Categories'));
      expect(openedCategories, isTrue);

      await tester.ensureVisible(find.text('Refresh Storefront'));
      await tester.tap(find.text('Refresh Storefront'));
      expect(refreshed, isTrue);
    });
  });

  group('CartScreen & Cart Persistence', () {
    testWidgets('shows empty state when bag is empty', (tester) async {
      await tester.pumpWidget(wrap(const CartScreen()));
      await tester.pumpAndSettle();

      expect(find.byType(AppEmptyWidget), findsOneWidget);
      expect(find.text('Your bag is waiting'), findsOneWidget);
      expect(find.text('Explore Products'), findsOneWidget);
    });

    testWidgets(
        'renders items, updates quantity & subtotal, removes and clears cart',
        (tester) async {
      final storage = _InMemoryStorageService();
      final container = ProviderContainer(
        overrides: [
          productRepositoryProvider.overrideWithValue(mockRepository),
          localStorageServiceProvider.overrideWithValue(storage),
          connectivityStatusProvider.overrideWith((_) => Stream.value(true)),
        ],
      );
      addTearDown(container.dispose);

      container.read(cartProvider.notifier).add(TestFixtures.sampleProduct);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            theme: AppTheme.light,
            home: const CartScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Shopping Bag'), findsOneWidget);
      expect(find.text('1 item ready'), findsOneWidget);
      expect(find.text('Essence Mascara Lash Princess'), findsOneWidget);
      expect(find.text('\$9.99'), findsWidgets);

      // Increment quantity
      await tester.tap(find.byIcon(Icons.add_rounded));
      await tester.pumpAndSettle();
      expect(find.text('2 items ready'), findsOneWidget);
      expect(find.text('\$19.98'), findsWidgets);

      // Decrement quantity
      await tester.tap(find.byIcon(Icons.remove_rounded));
      await tester.pumpAndSettle();
      expect(find.text('1 item ready'), findsOneWidget);

      // Open demo checkout dialog
      await tester.tap(find.text('Proceed to Checkout'));
      await tester.pumpAndSettle();
      expect(find.text('Demo Checkout'), findsOneWidget);
      await tester.tap(find.text('Continue Shopping'));
      await tester.pumpAndSettle();

      // Clear cart
      await tester.tap(find.text('Clear'));
      await tester.pumpAndSettle();
      expect(find.text('Your bag is waiting'), findsOneWidget);
    });

    test('persists cart items in LocalStorageService across containers', () {
      final storage = _InMemoryStorageService();

      final container1 = ProviderContainer(
        overrides: [localStorageServiceProvider.overrideWithValue(storage)],
      );
      container1.read(cartProvider.notifier).add(
            TestFixtures.sampleProduct,
            quantity: 3,
          );
      container1.dispose();

      final container2 = ProviderContainer(
        overrides: [localStorageServiceProvider.overrideWithValue(storage)],
      );
      addTearDown(container2.dispose);

      final restored = container2.read(cartProvider);
      expect(restored.length, 1);
      expect(restored[1]?.quantity, 3);
      expect(container2.read(cartTotalCountProvider), 3);
    });
  });

  group('Wishlist Persistence', () {
    test('persists wishlist items in LocalStorageService across containers',
        () {
      final storage = _InMemoryStorageService();

      final container1 = ProviderContainer(
        overrides: [localStorageServiceProvider.overrideWithValue(storage)],
      );
      container1
          .read(savedProductsProvider.notifier)
          .toggle(TestFixtures.sampleProduct);
      container1
          .read(savedProductsProvider.notifier)
          .toggle(TestFixtures.lowStockProduct);
      container1.dispose();

      final container2 = ProviderContainer(
        overrides: [localStorageServiceProvider.overrideWithValue(storage)],
      );
      final restored = container2.read(savedProductsProvider);
      expect(restored.length, 2);
      expect(
        container2
            .read(savedProductsProvider.notifier)
            .isSaved(TestFixtures.sampleProduct.id),
        isTrue,
      );
      expect(
        container2
            .read(savedProductsProvider.notifier)
            .isSaved(TestFixtures.lowStockProduct.id),
        isTrue,
      );

      // Removing one item persists across restart as well.
      container2
          .read(savedProductsProvider.notifier)
          .toggle(TestFixtures.sampleProduct);
      container2.dispose();

      final container3 = ProviderContainer(
        overrides: [localStorageServiceProvider.overrideWithValue(storage)],
      );
      addTearDown(container3.dispose);
      final afterRemoval = container3.read(savedProductsProvider);
      expect(afterRemoval.length, 1);
      expect(afterRemoval.containsKey(TestFixtures.lowStockProduct.id), isTrue);
    });
  });
}
