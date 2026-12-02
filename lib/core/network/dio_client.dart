import 'package:dio/dio.dart';
import '../constants/api_constants.dart';
import '../utils/app_logger.dart';
import 'api_exception.dart';

class DioClient {
  DioClient({Dio? dio})
      : _dio = dio ??
            Dio(
              BaseOptions(
                baseUrl: ApiConstants.baseUrl,
                connectTimeout: ApiConstants.connectTimeout,
                receiveTimeout: ApiConstants.receiveTimeout,
                headers: const {
                  'Accept': 'application/json',
                  'Content-Type': 'application/json',
                },
              ),
            ) {
    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          AppLogger.info(
            '--> ${options.method} ${options.uri}',
            name: 'DioClient',
          );
          handler.next(options);
        },
        onResponse: (response, handler) {
          AppLogger.info(
            '<-- ${response.statusCode} ${response.requestOptions.uri}',
            name: 'DioClient',
          );
          handler.next(response);
        },
        onError: (error, handler) {
          AppLogger.error(
            '<-- ERROR ${error.response?.statusCode} ${error.requestOptions.uri}: ${error.message}',
            name: 'DioClient',
          );
          handler.next(error);
        },
      ),
    );
  }

  final Dio _dio;

  Dio get dio => _dio;

  Future<Response<T>> get<T>(
    String path, {
    Map<String, dynamic>? queryParameters,
    CancelToken? cancelToken,
  }) async {
    try {
      return await _dio.get<T>(
        path,
        queryParameters: queryParameters,
        cancelToken: cancelToken,
      );
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    } catch (e) {
      throw ApiException(
        message: 'Unexpected error: $e',
        type: ApiExceptionType.unknown,
      );
    }
  }
}
