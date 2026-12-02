import '../../../../core/error/failures.dart';
import '../../../../core/network/api_exception.dart';
import '../../../../core/network/network_info.dart';
import '../../domain/entities/product.dart';
import '../../domain/repositories/product_repository.dart';
import '../datasources/product_local_datasource.dart';
import '../datasources/product_remote_datasource.dart';

class ProductRepositoryImpl implements ProductRepository {
  const ProductRepositoryImpl({
    required ProductRemoteDataSource remoteDataSource,
    required ProductLocalDataSource localDataSource,
    required NetworkInfo networkInfo,
  })  : _remoteDataSource = remoteDataSource,
        _localDataSource = localDataSource,
        _networkInfo = networkInfo;

  final ProductRemoteDataSource _remoteDataSource;
  final ProductLocalDataSource _localDataSource;
  final NetworkInfo _networkInfo;

  @override
  Future<PaginatedProducts> getProducts({
    required int limit,
    required int skip,
    String? category,
    String? searchQuery,
    ProductSortOption sortOption = ProductSortOption.defaultSort,
  }) async {
    final isConnected = await _networkInfo.isConnected;

    if (!isConnected) {
      final cached = _localDataSource.getCachedProductsPage(
        skip: skip,
        category: category,
        searchQuery: searchQuery,
        sortOption: sortOption,
      );
      if (cached != null) {
        return cached.toDomain(isFromCache: true);
      }
      throw const NetworkFailure();
    }

    try {
      final response = await _remoteDataSource.getProducts(
        limit: limit,
        skip: skip,
        category: category,
        searchQuery: searchQuery,
        sortOption: sortOption,
      );
      await _localDataSource.cacheProductsPage(
        response: response,
        category: category,
        searchQuery: searchQuery,
        sortOption: sortOption,
      );
      return response.toDomain();
    } on ApiException catch (e) {
      if (e.type == ApiExceptionType.network ||
          e.type == ApiExceptionType.timeout) {
        final cached = _localDataSource.getCachedProductsPage(
          skip: skip,
          category: category,
          searchQuery: searchQuery,
          sortOption: sortOption,
        );
        if (cached != null) {
          return cached.toDomain(isFromCache: true);
        }
      }
      throw _mapExceptionToFailure(e);
    } catch (e) {
      throw UnexpectedFailure(e.toString());
    }
  }

  @override
  Future<({Product product, bool isFromCache})> getProductDetails(
    int id,
  ) async {
    final isConnected = await _networkInfo.isConnected;

    if (!isConnected) {
      final cached = _localDataSource.getCachedProductDetails(id);
      if (cached != null) {
        return (product: cached.toDomain(), isFromCache: true);
      }
      throw const NetworkFailure();
    }

    try {
      final model = await _remoteDataSource.getProductDetails(id);
      await _localDataSource.cacheProductDetails(model);
      return (product: model.toDomain(), isFromCache: false);
    } on ApiException catch (e) {
      if (e.type == ApiExceptionType.network ||
          e.type == ApiExceptionType.timeout) {
        final cached = _localDataSource.getCachedProductDetails(id);
        if (cached != null) {
          return (product: cached.toDomain(), isFromCache: true);
        }
      }
      throw _mapExceptionToFailure(e);
    } catch (e) {
      throw UnexpectedFailure(e.toString());
    }
  }

  @override
  Future<List<ProductCategory>> getCategories() async {
    final isConnected = await _networkInfo.isConnected;

    if (!isConnected) {
      final cached = _localDataSource.getCachedCategories();
      if (cached != null) {
        return cached.map((c) => c.toDomain()).toList();
      }
      throw const NetworkFailure();
    }

    try {
      final categories = await _remoteDataSource.getCategories();
      await _localDataSource.cacheCategories(categories);
      return categories.map((c) => c.toDomain()).toList();
    } on ApiException catch (e) {
      if (e.type == ApiExceptionType.network ||
          e.type == ApiExceptionType.timeout) {
        final cached = _localDataSource.getCachedCategories();
        if (cached != null) {
          return cached.map((c) => c.toDomain()).toList();
        }
      }
      throw _mapExceptionToFailure(e);
    } catch (e) {
      throw UnexpectedFailure(e.toString());
    }
  }

  Failure _mapExceptionToFailure(ApiException e) {
    switch (e.type) {
      case ApiExceptionType.network:
      case ApiExceptionType.timeout:
        return NetworkFailure(e.message);
      case ApiExceptionType.notFound:
        return NotFoundFailure(e.message);
      case ApiExceptionType.badResponse:
        return ServerFailure(e.message);
      case ApiExceptionType.cancelled:
      case ApiExceptionType.unknown:
        return UnexpectedFailure(e.message);
    }
  }
}
