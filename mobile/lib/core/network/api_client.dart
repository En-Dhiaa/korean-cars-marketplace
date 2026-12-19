import 'package:dio/dio.dart';
import '../config/app_config.dart';
import '../error/failures.dart';
import '../storage/secure_storage_service.dart';

class ApiClient {
  final Dio dio;
  final SecureStorageService storage;

  ApiClient(this.storage)
      : dio = Dio(
          BaseOptions(
            baseUrl: storage.getServerUrl()?.isNotEmpty == true
                ? storage.getServerUrl()!
                : AppConfig.defaultApiBaseUrl,
            connectTimeout: const Duration(seconds: 15),
            receiveTimeout: const Duration(seconds: 25),
            headers: const {'Accept': 'application/json'},
          ),
        ) {
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          final token = await storage.getToken();
          if (token != null && token.isNotEmpty) {
            options.headers['Authorization'] = 'Bearer $token';
          }
          handler.next(options);
        },
      ),
    );
  }

  String get baseUrl => dio.options.baseUrl;

  Future<void> updateBaseUrl(String newUrl) async {
    final clean = newUrl.trim().replaceAll(RegExp(r'/+$'), '');
    dio.options.baseUrl = clean;
    await storage.setServerUrl(clean);
  }

  AppFailure mapError(Object error) {
    if (error is DioException) {
      if (error.type == DioExceptionType.connectionTimeout ||
          error.type == DioExceptionType.receiveTimeout ||
          error.type == DioExceptionType.connectionError) {
        return const AppFailure(
          code: 'NETWORK_ERROR',
          message: 'Unable to reach the server. Check your internet connection or server URL.',
        );
      }
      final resp = error.response;
      if (resp != null && resp.data is Map) {
        final data = resp.data as Map;
        return AppFailure(
          code: (data['errorCode'] ?? 'HTTP_ERROR').toString(),
          message: (data['message'] ?? 'Request failed').toString(),
          statusCode: resp.statusCode,
        );
      }
      return AppFailure(
        code: 'HTTP_ERROR',
        message: error.message ?? 'Unexpected network error',
        statusCode: resp?.statusCode,
      );
    }
    return AppFailure(code: 'UNKNOWN', message: error.toString());
  }
}
