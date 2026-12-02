import 'dart:convert';
import 'dart:typed_data';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:product_explorer/core/error/failures.dart';
import 'package:product_explorer/core/network/dio_client.dart';
import 'package:product_explorer/core/network/network_info.dart';
import 'package:product_explorer/features/products/data/datasources/product_local_datasource.dart';
import 'package:product_explorer/features/products/data/datasources/product_remote_datasource.dart';
import 'package:product_explorer/features/products/data/models/product_model.dart';
import 'package:product_explorer/features/products/data/repositories/product_repository_impl.dart';
import 'package:product_explorer/features/products/domain/entities/product.dart';
import '../../../helpers/test_fixtures.dart';

class MockProductLocalDataSource extends Mock
    implements ProductLocalDataSource {}

class MockNetworkInfo extends Mock implements NetworkInfo {}

class FakeHttpClientAdapter implements HttpClientAdapter {
  FakeHttpClientAdapter(this.onFetch);

  final Future<ResponseBody> Function(RequestOptions options) onFetch;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) =>
      onFetch(options);

  @override
  void close({bool force = false}) {}
}

void main() {
  late MockProductLocalDataSource localDataSource;
  late MockNetworkInfo networkInfo;

  setUpAll(() {
    registerFallbackValue(
      ProductsResponseModel.fromJson(TestFixtures.productsResponseJson),
    );
    registerFallbackValue(ProductModel.fromJson(TestFixtures.fullProductJson));
    registerFallbackValue(ProductSortOption.defaultSort);
  });

  setUp(() {
    localDataSource = MockProductLocalDataSource();
    networkInfo = MockNetworkInfo();

    when(
      () => localDataSource.cacheProductsPage(
        response: any(named: 'response'),
        category: any(named: 'category'),
        searchQuery: any(named: 'searchQuery'),
        sortOption: any(named: 'sortOption'),
      ),
    ).thenAnswer((_) async {});
    when(() => localDataSource.cacheProductDetails(any()))
        .thenAnswer((_) async {});
    when(() => localDataSource.cacheCategories(any())).thenAnswer((_) async {});
  });

  DioClient createMockedDioClient(
    Future<ResponseBody> Function(RequestOptions options) handler,
  ) {
    final dio = Dio(BaseOptions(baseUrl: 'https://dummyjson.com'));
    dio.httpClientAdapter = FakeHttpClientAdapter(handler);
    return DioClient(dio: dio);
  }

  group('ProductRepositoryImpl with mocked Dio', () {
    test('fetches products online, caches response, and maps pagination',
        () async {
      when(() => networkInfo.isConnected).thenAnswer((_) async => true);

      late RequestOptions capturedOptions;
      final dioClient = createMockedDioClient((options) async {
        capturedOptions = options;
        return ResponseBody.fromString(
          jsonEncode(TestFixtures.productsResponseJson),
          200,
          headers: {
            Headers.contentTypeHeader: [Headers.jsonContentType],
          },
        );
      });

      final repo = ProductRepositoryImpl(
        remoteDataSource: ProductRemoteDataSourceImpl(dioClient),
        localDataSource: localDataSource,
        networkInfo: networkInfo,
      );

      final result = await repo.getProducts(
        limit: 10,
        skip: 0,
        sortOption: ProductSortOption.priceAsc,
      );

      expect(capturedOptions.path, '/products');
      expect(capturedOptions.queryParameters['limit'], 10);
      expect(capturedOptions.queryParameters['skip'], 0);
      expect(capturedOptions.queryParameters['sortBy'], 'price');
      expect(capturedOptions.queryParameters['order'], 'asc');

      expect(result.products.length, 2);
      expect(result.total, 20);
      expect(result.hasMore, isTrue);
      expect(result.isFromCache, isFalse);

      verify(
        () => localDataSource.cacheProductsPage(
          response: any(named: 'response'),
          category: null,
          searchQuery: null,
          sortOption: ProductSortOption.priceAsc,
        ),
      ).called(1);
    });

    test('routes search queries to /products/search?q=...', () async {
      when(() => networkInfo.isConnected).thenAnswer((_) async => true);

      late RequestOptions capturedOptions;
      final dioClient = createMockedDioClient((options) async {
        capturedOptions = options;
        return ResponseBody.fromString(
          jsonEncode(TestFixtures.productsResponseJson),
          200,
          headers: {
            Headers.contentTypeHeader: [Headers.jsonContentType],
          },
        );
      });

      final repo = ProductRepositoryImpl(
        remoteDataSource: ProductRemoteDataSourceImpl(dioClient),
        localDataSource: localDataSource,
        networkInfo: networkInfo,
      );

      await repo.getProducts(limit: 10, skip: 0, searchQuery: 'mascara');

      expect(capturedOptions.path, '/products/search');
      expect(capturedOptions.queryParameters['q'], 'mascara');
    });

    test('returns cached products when offline and cache is available',
        () async {
      when(() => networkInfo.isConnected).thenAnswer((_) async => false);
      when(
        () => localDataSource.getCachedProductsPage(
          skip: 0,
          category: null,
          searchQuery: null,
          sortOption: ProductSortOption.defaultSort,
        ),
      ).thenReturn(
        ProductsResponseModel.fromJson(TestFixtures.productsResponseJson),
      );

      final dioClient = createMockedDioClient((_) async {
        throw StateError('Should not make network request when offline');
      });

      final repo = ProductRepositoryImpl(
        remoteDataSource: ProductRemoteDataSourceImpl(dioClient),
        localDataSource: localDataSource,
        networkInfo: networkInfo,
      );

      final result = await repo.getProducts(limit: 10, skip: 0);
      expect(result.products.length, 2);
      expect(result.isFromCache, isTrue);
    });

    test('throws NetworkFailure when offline and no cache exists', () async {
      when(() => networkInfo.isConnected).thenAnswer((_) async => false);
      when(
        () => localDataSource.getCachedProductsPage(
          skip: 0,
          category: null,
          searchQuery: null,
          sortOption: ProductSortOption.defaultSort,
        ),
      ).thenReturn(null);

      final dioClient = createMockedDioClient((_) async {
        throw StateError('Should not be called');
      });

      final repo = ProductRepositoryImpl(
        remoteDataSource: ProductRemoteDataSourceImpl(dioClient),
        localDataSource: localDataSource,
        networkInfo: networkInfo,
      );

      expect(
        () => repo.getProducts(limit: 10, skip: 0),
        throwsA(isA<NetworkFailure>()),
      );
    });

    test('throws NotFoundFailure on HTTP 404 for product details', () async {
      when(() => networkInfo.isConnected).thenAnswer((_) async => true);

      final dioClient = createMockedDioClient((options) async {
        return ResponseBody.fromString(
          jsonEncode({'message': 'Product with id 999 not found'}),
          404,
          headers: {
            Headers.contentTypeHeader: [Headers.jsonContentType],
          },
        );
      });

      final repo = ProductRepositoryImpl(
        remoteDataSource: ProductRemoteDataSourceImpl(dioClient),
        localDataSource: localDataSource,
        networkInfo: networkInfo,
      );

      expect(
        () => repo.getProductDetails(999),
        throwsA(isA<NotFoundFailure>()),
      );
    });

    test('throws ServerFailure on HTTP 500', () async {
      when(() => networkInfo.isConnected).thenAnswer((_) async => true);

      final dioClient = createMockedDioClient((options) async {
        return ResponseBody.fromString(
          'Internal Server Error',
          500,
        );
      });

      final repo = ProductRepositoryImpl(
        remoteDataSource: ProductRemoteDataSourceImpl(dioClient),
        localDataSource: localDataSource,
        networkInfo: networkInfo,
      );

      expect(
        () => repo.getProducts(limit: 10, skip: 0),
        throwsA(isA<ServerFailure>()),
      );
    });
  });
}
