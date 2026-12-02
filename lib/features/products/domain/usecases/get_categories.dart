import '../entities/product.dart';
import '../repositories/product_repository.dart';

class GetCategories {
  const GetCategories(this._repository);

  final ProductRepository _repository;

  Future<List<ProductCategory>> call() {
    return _repository.getCategories();
  }
}
