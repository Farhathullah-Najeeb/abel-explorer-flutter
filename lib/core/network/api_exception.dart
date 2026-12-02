import 'package:dio/dio.dart';

enum ApiExceptionType {
  network,
  timeout,
  badResponse,
  notFound,
  cancelled,
  unknown,
}

class ApiException implements Exception {
  const ApiException({
    required this.message,
    required this.type,
    this.statusCode,
  });

  final String message;
  final ApiExceptionType type;
  final int? statusCode;

  factory ApiException.fromDioException(DioException error) {
    switch (error.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
      case DioExceptionType.transformTimeout:
        return const ApiException(
          message: 'Connection timed out. Please try again.',
          type: ApiExceptionType.timeout,
        );
      case DioExceptionType.connectionError:
        return const ApiException(
          message:
              'Unable to connect to the server. Please check your internet connection.',
          type: ApiExceptionType.network,
        );
      case DioExceptionType.cancel:
        return const ApiException(
          message: 'Request was cancelled.',
          type: ApiExceptionType.cancelled,
        );
      case DioExceptionType.badResponse:
        final status = error.response?.statusCode;
        if (status == 404) {
          return const ApiException(
            message: 'Product not found.',
            type: ApiExceptionType.notFound,
            statusCode: 404,
          );
        }
        return ApiException(
          message: status != null && status >= 500
              ? 'Server error ($status). Please try again later.'
              : 'Request failed (${status ?? 'unknown error'}).',
          type: ApiExceptionType.badResponse,
          statusCode: status,
        );
      case DioExceptionType.badCertificate:
      case DioExceptionType.unknown:
        return const ApiException(
          message:
              'Network error occurred. Please check your connection and try again.',
          type: ApiExceptionType.unknown,
        );
    }
  }

  @override
  String toString() => 'ApiException($type, $statusCode): $message';
}
