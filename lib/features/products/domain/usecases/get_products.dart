import '../entities/product.dart';
import '../repositories/product_repository.dart';

class GetProducts {
  const GetProducts(this._repository);

  final ProductRepository _repository;

  Future<PaginatedProducts> call({
    required int limit,
    required int skip,
    String? category,
    ProductSortOption sortOption = ProductSortOption.defaultSort,
  }) {
    return _repository.getProducts(
      limit: limit,
      skip: skip,
      category: category,
      sortOption: sortOption,
    );
  }
}
