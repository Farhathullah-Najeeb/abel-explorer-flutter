abstract final class ApiConstants {
  static const String baseUrl = 'https://dummyjson.com';
  static const String productsEndpoint = '/products';
  static const String searchProductsEndpoint = '/products/search';
  static const String categoriesEndpoint = '/products/categories';
  static String productByIdEndpoint(int id) => '/products/$id';
  static String productsByCategoryEndpoint(String category) =>
      '/products/category/$category';

  static const int defaultPageSize = 10;
  static const Duration connectTimeout = Duration(seconds: 15);
  static const Duration receiveTimeout = Duration(seconds: 15);
}
