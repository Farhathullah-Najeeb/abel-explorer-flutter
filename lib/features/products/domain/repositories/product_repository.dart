import '../entities/product.dart';

abstract interface class ProductRepository {
  Future<PaginatedProducts> getProducts({
    required int limit,
    required int skip,
    String? category,
    String? searchQuery,
    ProductSortOption sortOption = ProductSortOption.defaultSort,
  });

  Future<({Product product, bool isFromCache})> getProductDetails(int id);

  Future<List<ProductCategory>> getCategories();
}
