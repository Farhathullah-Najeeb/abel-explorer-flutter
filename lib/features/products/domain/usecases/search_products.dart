import '../entities/product.dart';
import '../repositories/product_repository.dart';

class SearchProducts {
  const SearchProducts(this._repository);

  final ProductRepository _repository;

  Future<PaginatedProducts> call({
    required String query,
    required int limit,
    required int skip,
    ProductSortOption sortOption = ProductSortOption.defaultSort,
  }) {
    return _repository.getProducts(
      limit: limit,
      skip: skip,
      searchQuery: query,
      sortOption: sortOption,
    );
  }
}
