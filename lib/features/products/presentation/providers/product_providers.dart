import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/api_constants.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/network/dio_client.dart';
import '../../../../core/network/network_info.dart';
import '../../../../core/storage/local_storage_service.dart';
import '../../../../core/utils/formatters.dart';
import '../../data/datasources/product_local_datasource.dart';
import '../../data/datasources/product_remote_datasource.dart';
import '../../data/models/product_model.dart';
import '../../data/repositories/product_repository_impl.dart';
import '../../domain/entities/product.dart';
import '../../domain/repositories/product_repository.dart';
import '../../domain/usecases/get_categories.dart';
import '../../domain/usecases/get_product_details.dart';
import '../../domain/usecases/get_products.dart';
import '../../domain/usecases/search_products.dart';

// ---------------------------------------------------------------------------
// Core & Data Layer Providers
// ---------------------------------------------------------------------------

final dioClientProvider = Provider<DioClient>((ref) => DioClient());

final localStorageServiceProvider = Provider<LocalStorageService>(
  (ref) => LocalStorageService(),
);

final networkInfoProvider = Provider<NetworkInfo>((ref) => NetworkInfoImpl());

final connectivityStatusProvider = StreamProvider<bool>((ref) {
  final networkInfo = ref.watch(networkInfoProvider);
  return networkInfo.onConnectivityChanged;
});

final productRemoteDataSourceProvider = Provider<ProductRemoteDataSource>(
  (ref) => ProductRemoteDataSourceImpl(ref.watch(dioClientProvider)),
);

final productLocalDataSourceProvider = Provider<ProductLocalDataSource>(
  (ref) => ProductLocalDataSourceImpl(ref.watch(localStorageServiceProvider)),
);

final productRepositoryProvider = Provider<ProductRepository>(
  (ref) => ProductRepositoryImpl(
    remoteDataSource: ref.watch(productRemoteDataSourceProvider),
    localDataSource: ref.watch(productLocalDataSourceProvider),
    networkInfo: ref.watch(networkInfoProvider),
  ),
);

final getProductsUseCaseProvider = Provider<GetProducts>(
  (ref) => GetProducts(ref.watch(productRepositoryProvider)),
);

final searchProductsUseCaseProvider = Provider<SearchProducts>(
  (ref) => SearchProducts(ref.watch(productRepositoryProvider)),
);

final getProductDetailsUseCaseProvider = Provider<GetProductDetails>(
  (ref) => GetProductDetails(ref.watch(productRepositoryProvider)),
);

final getCategoriesUseCaseProvider = Provider<GetCategories>(
  (ref) => GetCategories(ref.watch(productRepositoryProvider)),
);

// ---------------------------------------------------------------------------
// Categories Provider
// ---------------------------------------------------------------------------

final categoriesProvider =
    FutureProvider<List<ProductCategory>>((ref) async {
  final getCategories = ref.watch(getCategoriesUseCaseProvider);
  return getCategories();
});

// ---------------------------------------------------------------------------
// Product List State & Notifier
// ---------------------------------------------------------------------------

class ProductListState {
  const ProductListState({
    this.products = const [],
    this.total = 0,
    this.hasMore = false,
    this.isLoadingMore = false,
    this.paginationError,
    this.isFromCache = false,
    this.selectedCategory,
    this.searchQuery = '',
    this.sortOption = ProductSortOption.defaultSort,
  });

  final List<Product> products;
  final int total;
  final bool hasMore;
  final bool isLoadingMore;
  final String? paginationError;
  final bool isFromCache;
  final String? selectedCategory;
  final String searchQuery;
  final ProductSortOption sortOption;

  ProductListState copyWith({
    List<Product>? products,
    int? total,
    bool? hasMore,
    bool? isLoadingMore,
    String? paginationError,
    bool clearPaginationError = false,
    bool? isFromCache,
    String? selectedCategory,
    bool clearCategory = false,
    String? searchQuery,
    ProductSortOption? sortOption,
  }) {
    return ProductListState(
      products: products ?? this.products,
      total: total ?? this.total,
      hasMore: hasMore ?? this.hasMore,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      paginationError:
          clearPaginationError ? null : (paginationError ?? this.paginationError),
      isFromCache: isFromCache ?? this.isFromCache,
      selectedCategory:
          clearCategory ? null : (selectedCategory ?? this.selectedCategory),
      searchQuery: searchQuery ?? this.searchQuery,
      sortOption: sortOption ?? this.sortOption,
    );
  }
}

final productListProvider =
    AsyncNotifierProvider<ProductListNotifier, ProductListState>(
  ProductListNotifier.new,
);

class ProductListNotifier extends AsyncNotifier<ProductListState> {
  int _requestToken = 0;
  Timer? _searchDebounce;

  String? _selectedCategory;
  String _searchQuery = '';
  ProductSortOption _sortOption = ProductSortOption.defaultSort;

  @override
  Future<ProductListState> build() async {
    ref.onDispose(() {
      _searchDebounce?.cancel();
    });

    // Automatically refresh when connectivity is online and cached data is shown.
    ref.listen<AsyncValue<bool>>(connectivityStatusProvider, (previous, next) {
      final isOnline = next.valueOrNull == true;
      final current = state.valueOrNull;
      if (isOnline && (current?.isFromCache ?? false)) {
        refresh();
      }
    });

    return _fetchFirstPage();
  }

  Future<ProductListState> _fetchFirstPage() async {
    final token = ++_requestToken;
    final category = _selectedCategory;
    final query = _searchQuery;
    final sort = _sortOption;

    final result = await _loadPage(
      skip: 0,
      category: category,
      query: query,
      sort: sort,
    );

    if (token != _requestToken && state.hasValue) {
      return state.requireValue;
    }

    return ProductListState(
      products: result.products,
      total: result.total,
      hasMore: result.hasMore,
      isFromCache: result.isFromCache,
      selectedCategory: category,
      searchQuery: query,
      sortOption: sort,
    );
  }

  Future<PaginatedProducts> _loadPage({
    required int skip,
    required String? category,
    required String query,
    required ProductSortOption sort,
  }) {
    if (query.trim().isNotEmpty) {
      return ref.read(searchProductsUseCaseProvider).call(
            query: query.trim(),
            limit: ApiConstants.defaultPageSize,
            skip: skip,
            sortOption: sort,
          );
    }

    return ref.read(getProductsUseCaseProvider).call(
          limit: ApiConstants.defaultPageSize,
          skip: skip,
          category: category,
          sortOption: sort,
        );
  }

  Future<void> refresh() async {
    final token = ++_requestToken;
    state = const AsyncLoading();
    final nextState = await AsyncValue.guard(() async {
      final result = await _loadPage(
        skip: 0,
        category: _selectedCategory,
        query: _searchQuery,
        sort: _sortOption,
      );
      return ProductListState(
        products: result.products,
        total: result.total,
        hasMore: result.hasMore,
        isFromCache: result.isFromCache,
        selectedCategory: _selectedCategory,
        searchQuery: _searchQuery,
        sortOption: _sortOption,
      );
    });
    if (token == _requestToken) {
      state = nextState;
    }
  }

  Future<void> loadMore() async {
    final current = state.valueOrNull;
    if (current == null || !current.hasMore || current.isLoadingMore) {
      return;
    }

    final token = _requestToken;
    state = AsyncData(
      current.copyWith(isLoadingMore: true, clearPaginationError: true),
    );

    try {
      final result = await _loadPage(
        skip: current.products.length,
        category: current.selectedCategory,
        query: current.searchQuery,
        sort: current.sortOption,
      );

      if (token != _requestToken) return;

      final existingIds = current.products.map((p) => p.id).toSet();
      final newItems = result.products
          .where((product) => !existingIds.contains(product.id))
          .toList();
      final combined = [...current.products, ...newItems];

      state = AsyncData(
        current.copyWith(
          products: combined,
          total: result.total,
          hasMore: combined.length < result.total && result.products.isNotEmpty,
          isLoadingMore: false,
          isFromCache: current.isFromCache || result.isFromCache,
          clearPaginationError: true,
        ),
      );
    } catch (e) {
      if (token != _requestToken) return;
      final message = e is Failure ? e.message : 'Failed to load more products.';
      state = AsyncData(
        current.copyWith(
          isLoadingMore: false,
          paginationError: message,
        ),
      );
    }
  }

  void updateSearchQuery(String query) {
    if (_searchQuery == query) return;
    _searchQuery = query;
    _searchDebounce?.cancel();

    if (query.trim().isEmpty) {
      refresh();
      return;
    }

    _searchDebounce = Timer(const Duration(milliseconds: 400), () {
      refresh();
    });
  }

  void clearSearch() {
    _searchDebounce?.cancel();
    if (_searchQuery.isEmpty) return;
    _searchQuery = '';
    refresh();
  }

  void selectCategory(String? category) {
    if (_selectedCategory == category) return;
    _selectedCategory = category;
    // Clear search when switching categories so category filter is unambiguous.
    if (_searchQuery.isNotEmpty) {
      _searchDebounce?.cancel();
      _searchQuery = '';
    }
    refresh();
  }

  void setSortOption(ProductSortOption option) {
    if (_sortOption == option) return;
    _sortOption = option;
    refresh();
  }
}

// ---------------------------------------------------------------------------
// Product Details Provider
// ---------------------------------------------------------------------------

final productDetailsProvider = FutureProvider.autoDispose
    .family<({Product product, bool isFromCache}), int>((ref, productId) async {
  final getProductDetails = ref.watch(getProductDetailsUseCaseProvider);
  return getProductDetails(productId);
});

// ---------------------------------------------------------------------------
// Saved Products & Cart Providers
// ---------------------------------------------------------------------------

Map<String, dynamic> _productToJson(Product p) => ProductModel(
      id: p.id,
      title: p.title,
      description: p.description,
      category: p.category,
      price: p.price,
      discountPercentage: p.discountPercentage,
      rating: p.rating,
      stock: p.stock,
      tags: p.tags,
      brand: p.brand,
      sku: p.sku,
      weight: p.weight,
      dimensions: p.dimensions != null
          ? DimensionsModel(
              width: p.dimensions!.width,
              height: p.dimensions!.height,
              depth: p.dimensions!.depth,
            )
          : null,
      warrantyInformation: p.warrantyInformation,
      shippingInformation: p.shippingInformation,
      availabilityStatus: p.availabilityStatus,
      returnPolicy: p.returnPolicy,
      minimumOrderQuantity: p.minimumOrderQuantity,
      thumbnail: p.thumbnail,
      images: p.images,
    ).toJson();

final savedProductsProvider =
    NotifierProvider<SavedProductsNotifier, Map<int, Product>>(
  SavedProductsNotifier.new,
);

class SavedProductsNotifier extends Notifier<Map<int, Product>> {
  static const String _wishlistCacheKey = 'persisted_wishlist_items';

  @override
  Map<int, Product> build() {
    final storage = ref.watch(localStorageServiceProvider);
    final raw = storage.getJson(_wishlistCacheKey, isMetadata: true);
    if (raw == null) return const {};
    final itemsList = raw['items'];
    if (itemsList is! List) return const {};

    final restored = <int, Product>{};
    for (final entry in itemsList) {
      if (entry is! Map<String, dynamic>) continue;
      try {
        final product = ProductModel.fromJson(entry).toDomain();
        restored[product.id] = product;
      } catch (_) {
        // Ignore malformed persisted wishlist entry.
      }
    }
    return restored;
  }

  void _persist(Map<int, Product> wishlist) {
    final storage = ref.read(localStorageServiceProvider);
    final encoded = wishlist.values.map(_productToJson).toList();
    storage.putJson(_wishlistCacheKey, {'items': encoded}, isMetadata: true);
  }

  void toggle(Product product) {
    final next = Map<int, Product>.from(state);
    if (next.containsKey(product.id)) {
      next.remove(product.id);
    } else {
      next[product.id] = product;
    }
    state = next;
    _persist(next);
  }

  bool isSaved(int productId) => state.containsKey(productId);
}

class CartItem {
  const CartItem({required this.product, required this.quantity});

  final Product product;
  final int quantity;
}

final cartProvider = NotifierProvider<CartNotifier, Map<int, CartItem>>(
  CartNotifier.new,
);

class CartNotifier extends Notifier<Map<int, CartItem>> {
  static const String _cartCacheKey = 'persisted_cart_items';

  @override
  Map<int, CartItem> build() {
    final storage = ref.watch(localStorageServiceProvider);
    final raw = storage.getJson(_cartCacheKey, isMetadata: true);
    if (raw == null) return const {};
    final itemsList = raw['items'];
    if (itemsList is! List) return const {};

    final restored = <int, CartItem>{};
    for (final entry in itemsList) {
      if (entry is! Map<String, dynamic>) continue;
      final productJson = entry['product'];
      final qty = entry['quantity'];
      if (productJson is Map<String, dynamic> && qty is int && qty > 0) {
        try {
          final product = ProductModel.fromJson(productJson).toDomain();
          restored[product.id] = CartItem(product: product, quantity: qty);
        } catch (_) {
          // Ignore malformed persisted cart entry.
        }
      }
    }
    return restored;
  }

  void _persist(Map<int, CartItem> cart) {
    final storage = ref.read(localStorageServiceProvider);
    final encoded = cart.values
        .map(
          (item) => {
            'quantity': item.quantity,
            'product': _productToJson(item.product),
          },
        )
        .toList();
    storage.putJson(_cartCacheKey, {'items': encoded}, isMetadata: true);
  }

  void add(Product product, {int quantity = 1}) {
    if (quantity <= 0) return;
    final next = Map<int, CartItem>.from(state);
    final existing = next[product.id];
    final maxStock = product.stock > 0 ? product.stock : 99;
    final newQty = ((existing?.quantity ?? 0) + quantity).clamp(1, maxStock);
    next[product.id] = CartItem(
      product: product,
      quantity: newQty,
    );
    state = next;
    _persist(next);
  }

  void remove(int productId) {
    final next = Map<int, CartItem>.from(state)..remove(productId);
    state = next;
    _persist(next);
  }

  void setQuantity(int productId, int quantity) {
    final next = Map<int, CartItem>.from(state);
    final existing = next[productId];
    if (existing == null) return;
    if (quantity <= 0) {
      next.remove(productId);
    } else {
      final maxStock = existing.product.stock > 0 ? existing.product.stock : 99;
      next[productId] = CartItem(
        product: existing.product,
        quantity: quantity.clamp(1, maxStock),
      );
    }
    state = next;
    _persist(next);
  }

  void clear() {
    state = const {};
    _persist(const {});
  }
}

final cartTotalCountProvider = Provider<int>((ref) {
  final items = ref.watch(cartProvider);
  return items.values.fold(0, (sum, item) => sum + item.quantity);
});

final cartSubtotalProvider = Provider<double>((ref) {
  final items = ref.watch(cartProvider);
  return items.values.fold(
    0.0,
    (sum, item) => sum + (item.product.price * item.quantity),
  );
});

final cartDiscountSavingsProvider = Provider<double>((ref) {
  final items = ref.watch(cartProvider);
  return items.values.fold(0.0, (sum, item) {
    final original = Formatters.calculateOriginalPrice(
      price: item.product.price,
      discountPercentage: item.product.discountPercentage,
    );
    if (original == null || original <= item.product.price) return sum;
    return sum + ((original - item.product.price) * item.quantity);
  });
});

final activeNavTabProvider = StateProvider<int>((ref) => 0);
