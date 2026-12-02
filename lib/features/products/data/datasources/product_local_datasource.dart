import '../../../../core/storage/local_storage_service.dart';
import '../../domain/entities/product.dart';
import '../models/product_model.dart';

abstract interface class ProductLocalDataSource {
  Future<void> cacheProductsPage({
    required ProductsResponseModel response,
    String? category,
    String? searchQuery,
    ProductSortOption sortOption = ProductSortOption.defaultSort,
  });

  ProductsResponseModel? getCachedProductsPage({
    required int skip,
    String? category,
    String? searchQuery,
    ProductSortOption sortOption = ProductSortOption.defaultSort,
  });

  Future<void> cacheProductDetails(ProductModel product);

  ProductModel? getCachedProductDetails(int id);

  Future<void> cacheCategories(List<CategoryModel> categories);

  List<CategoryModel>? getCachedCategories();
}

class ProductLocalDataSourceImpl implements ProductLocalDataSource {
  const ProductLocalDataSourceImpl(this._storage);

  final LocalStorageService _storage;

  String _pageCacheKey({
    required int skip,
    String? category,
    String? searchQuery,
    ProductSortOption sortOption = ProductSortOption.defaultSort,
  }) {
    final normalizedCategory = category?.trim() ?? 'all';
    final normalizedQuery = searchQuery?.trim().toLowerCase() ?? '';
    return 'products_${normalizedCategory}_${normalizedQuery}_${sortOption.name}_$skip';
  }

  @override
  Future<void> cacheProductsPage({
    required ProductsResponseModel response,
    String? category,
    String? searchQuery,
    ProductSortOption sortOption = ProductSortOption.defaultSort,
  }) async {
    final key = _pageCacheKey(
      skip: response.skip,
      category: category,
      searchQuery: searchQuery,
      sortOption: sortOption,
    );
    await _storage.putJson(key, response.toJson());

    // Also cache individual product details for offline drill-down.
    for (final product in response.products) {
      await cacheProductDetails(product);
    }
  }

  @override
  ProductsResponseModel? getCachedProductsPage({
    required int skip,
    String? category,
    String? searchQuery,
    ProductSortOption sortOption = ProductSortOption.defaultSort,
  }) {
    final key = _pageCacheKey(
      skip: skip,
      category: category,
      searchQuery: searchQuery,
      sortOption: sortOption,
    );
    final json = _storage.getJson(key);
    if (json == null) return null;
    try {
      return ProductsResponseModel.fromJson(json);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> cacheProductDetails(ProductModel product) async {
    await _storage.putJson('product_${product.id}', product.toJson());
  }

  @override
  ProductModel? getCachedProductDetails(int id) {
    final json = _storage.getJson('product_$id');
    if (json == null) return null;
    try {
      return ProductModel.fromJson(json);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> cacheCategories(List<CategoryModel> categories) async {
    await _storage.putJson(
      'categories',
      {'items': categories.map((c) => c.toJson()).toList()},
      isMetadata: true,
    );
  }

  @override
  List<CategoryModel>? getCachedCategories() {
    final json = _storage.getJson('categories', isMetadata: true);
    if (json == null) return null;
    final items = json['items'];
    if (items is! List) return null;
    try {
      return items.map(CategoryModel.fromDynamic).toList();
    } catch (_) {
      return null;
    }
  }
}
