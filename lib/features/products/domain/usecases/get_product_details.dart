import '../entities/product.dart';
import '../repositories/product_repository.dart';

class GetProductDetails {
  const GetProductDetails(this._repository);

  final ProductRepository _repository;

  Future<({Product product, bool isFromCache})> call(int id) {
    return _repository.getProductDetails(id);
  }
}
