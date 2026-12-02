import '../../../../core/constants/api_constants.dart';
import '../../../../core/network/api_exception.dart';
import '../../../../core/network/dio_client.dart';
import '../../domain/entities/product.dart';
import '../models/product_model.dart';

abstract interface class ProductRemoteDataSource {
  Future<ProductsResponseModel> getProducts({
    required int limit,
    required int skip,
    String? category,
    String? searchQuery,
    ProductSortOption sortOption = ProductSortOption.defaultSort,
  });

  Future<ProductModel> getProductDetails(int id);

  Future<List<CategoryModel>> getCategories();
}

class ProductRemoteDataSourceImpl implements ProductRemoteDataSource {
  const ProductRemoteDataSourceImpl(this._client);

  final DioClient _client;

  @override
  Future<ProductsResponseModel> getProducts({
    required int limit,
    required int skip,
    String? category,
    String? searchQuery,
    ProductSortOption sortOption = ProductSortOption.defaultSort,
  }) async {
    final queryParameters = <String, dynamic>{
      'limit': limit,
      'skip': skip,
      if (sortOption.sortBy != null) 'sortBy': sortOption.sortBy,
      if (sortOption.order != null) 'order': sortOption.order,
    };

    final String endpoint;
    final trimmedQuery = searchQuery?.trim() ?? '';
    if (trimmedQuery.isNotEmpty) {
      endpoint = ApiConstants.searchProductsEndpoint;
      queryParameters['q'] = trimmedQuery;
    } else if (category != null && category.trim().isNotEmpty) {
      endpoint = ApiConstants.productsByCategoryEndpoint(category.trim());
    } else {
      endpoint = ApiConstants.productsEndpoint;
    }

    final response = await _client.get<Map<String, dynamic>>(
      endpoint,
      queryParameters: queryParameters,
    );

    final data = response.data;
    if (data == null) {
      throw const ApiException(
        message: 'Invalid empty response from server.',
        type: ApiExceptionType.badResponse,
      );
    }

    return ProductsResponseModel.fromJson(data);
  }

  @override
  Future<ProductModel> getProductDetails(int id) async {
    final response = await _client.get<Map<String, dynamic>>(
      ApiConstants.productByIdEndpoint(id),
    );

    final data = response.data;
    if (data == null) {
      throw const ApiException(
        message: 'Product details could not be loaded.',
        type: ApiExceptionType.badResponse,
      );
    }

    return ProductModel.fromJson(data);
  }

  @override
  Future<List<CategoryModel>> getCategories() async {
    final response = await _client.get<List<dynamic>>(
      ApiConstants.categoriesEndpoint,
    );

    final data = response.data;
    if (data == null) {
      throw const ApiException(
        message: 'Categories could not be loaded.',
        type: ApiExceptionType.badResponse,
      );
    }

    return data
        .map(CategoryModel.fromDynamic)
        .where((cat) => cat.slug.isNotEmpty)
        .toList();
  }
}
