import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:product_explorer/core/error/failures.dart';
import 'package:product_explorer/features/products/domain/entities/product.dart';
import 'package:product_explorer/features/products/domain/repositories/product_repository.dart';
import 'package:product_explorer/features/products/presentation/providers/product_providers.dart';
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

  ProviderContainer createContainer() {
    return ProviderContainer(
      overrides: [
        productRepositoryProvider.overrideWithValue(mockRepository),
        connectivityStatusProvider.overrideWith((ref) => Stream.value(true)),
      ],
    );
  }

  group('ProductListNotifier', () {
    test('loads initial products successfully', () async {
      when(
        () => mockRepository.getProducts(
          limit: any(named: 'limit'),
          skip: 0,
          category: null,
          searchQuery: null,
          sortOption: ProductSortOption.defaultSort,
        ),
      ).thenAnswer(
        (_) async => PaginatedProducts(
          products: [TestFixtures.sampleProduct],
          total: 2,
          skip: 0,
          limit: 10,
        ),
      );

      final container = createContainer();
      addTearDown(container.dispose);

      final state = await container.read(productListProvider.future);
      expect(state.products.length, 1);
      expect(state.products.first.id, 1);
      expect(state.hasMore, isTrue);
      expect(state.isFromCache, isFalse);
    });

    test('transitions to AsyncError when initial fetch fails', () async {
      when(
        () => mockRepository.getProducts(
          limit: any(named: 'limit'),
          skip: 0,
          category: any(named: 'category'),
          searchQuery: any(named: 'searchQuery'),
          sortOption: any(named: 'sortOption'),
        ),
      ).thenThrow(const NetworkFailure());

      final container = createContainer();
      addTearDown(container.dispose);

      await expectLater(
        container.read(productListProvider.future),
        throwsA(isA<NetworkFailure>()),
      );
      expect(container.read(productListProvider).hasError, isTrue);
    });

    test('loadMore appends next page and deduplicates existing products',
        () async {
      when(
        () => mockRepository.getProducts(
          limit: any(named: 'limit'),
          skip: 0,
          category: null,
          searchQuery: null,
          sortOption: ProductSortOption.defaultSort,
        ),
      ).thenAnswer(
        (_) async => PaginatedProducts(
          products: [TestFixtures.sampleProduct],
          total: 2,
          skip: 0,
          limit: 1,
        ),
      );

      when(
        () => mockRepository.getProducts(
          limit: any(named: 'limit'),
          skip: 1,
          category: null,
          searchQuery: null,
          sortOption: ProductSortOption.defaultSort,
        ),
      ).thenAnswer(
        (_) async => PaginatedProducts(
          products: [
            TestFixtures.sampleProduct, // duplicate id 1
            TestFixtures.lowStockProduct, // new id 2
          ],
          total: 2,
          skip: 1,
          limit: 1,
        ),
      );

      final container = createContainer();
      addTearDown(container.dispose);

      await container.read(productListProvider.future);
      await container.read(productListProvider.notifier).loadMore();

      final updated = container.read(productListProvider).requireValue;
      expect(updated.products.length, 2);
      expect(updated.products.map((p) => p.id).toList(), [1, 2]);
      expect(updated.hasMore, isFalse);
      expect(updated.isLoadingMore, isFalse);
    });

    test('selectCategory and setSortOption trigger filtered fetches', () async {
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
          total: 1,
          skip: 0,
          limit: 10,
        ),
      );

      final container = createContainer();
      addTearDown(container.dispose);

      await container.read(productListProvider.future);
      container.read(productListProvider.notifier).selectCategory('beauty');
      await Future<void>.delayed(Duration.zero);

      final afterCategory = container.read(productListProvider).requireValue;
      expect(afterCategory.selectedCategory, 'beauty');

      container
          .read(productListProvider.notifier)
          .setSortOption(ProductSortOption.priceAsc);
      await Future<void>.delayed(Duration.zero);

      final afterSort = container.read(productListProvider).requireValue;
      expect(afterSort.sortOption, ProductSortOption.priceAsc);
    });

    test('updateSearchQuery debounces search and clearSearch resets query',
        () async {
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
          total: 1,
          skip: 0,
          limit: 10,
        ),
      );

      final container = createContainer();
      addTearDown(container.dispose);

      await container.read(productListProvider.future);

      container.read(productListProvider.notifier).updateSearchQuery('mascara');
      await Future<void>.delayed(const Duration(milliseconds: 450));

      final searched = container.read(productListProvider).requireValue;
      expect(searched.searchQuery, 'mascara');

      container.read(productListProvider.notifier).clearSearch();
      await Future<void>.delayed(Duration.zero);

      final cleared = container.read(productListProvider).requireValue;
      expect(cleared.searchQuery, isEmpty);
    });
  });

  group('SavedProductsNotifier', () {
    test('toggles products in wishlist and reports saved status', () {
      final container = createContainer();
      addTearDown(container.dispose);

      final notifier = container.read(savedProductsProvider.notifier);
      expect(notifier.isSaved(TestFixtures.sampleProduct.id), isFalse);

      notifier.toggle(TestFixtures.sampleProduct);
      expect(notifier.isSaved(TestFixtures.sampleProduct.id), isTrue);
      expect(container.read(savedProductsProvider).length, 1);

      notifier.toggle(TestFixtures.sampleProduct);
      expect(notifier.isSaved(TestFixtures.sampleProduct.id), isFalse);
      expect(container.read(savedProductsProvider), isEmpty);
    });
  });

  group('productDetailsProvider', () {
    test('loads product details by ID', () async {
      when(() => mockRepository.getProductDetails(1)).thenAnswer(
        (_) async => (product: TestFixtures.sampleProduct, isFromCache: false),
      );

      final container = createContainer();
      addTearDown(container.dispose);

      final details = await container.read(productDetailsProvider(1).future);
      expect(details.product.id, 1);
      expect(details.product.title, 'Essence Mascara Lash Princess');
      expect(details.isFromCache, isFalse);
    });
  });
}
