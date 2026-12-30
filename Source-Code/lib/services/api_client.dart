import 'package:dio/dio.dart';

import '../constants/app_constants.dart';
import '../models/api_response.dart';
import 'api_config.dart';
import 'api_interceptors.dart';
import 'error_handler.dart';
import 'secure_storage_service.dart';

/// Centralized HTTP client for all TyreTrack backend REST requests.
class ApiClient {
  ApiClient({
    required SecureStorageService secureStorage,
    SessionExpiredCallback? onSessionExpired,
    Dio? dio,
  }) : _dio = dio ??
            Dio(
              BaseOptions(
                baseUrl: ApiConfig.baseUrl,
                connectTimeout: AppConstants.connectTimeout,
                receiveTimeout: AppConstants.receiveTimeout,
                sendTimeout: AppConstants.sendTimeout,
                headers: const {
                  'Content-Type': 'application/json',
                  'Accept': 'application/json',
                },
              ),
            ) {
    _dio.interceptors.add(
      AuthInterceptor(
        dio: _dio,
        storage: secureStorage,
        onSessionExpired: onSessionExpired,
      ),
    );
    if (ApiConfig.enableNetworkLogging) {
      _dio.interceptors.add(const SafeLogInterceptor());
    }
  }

  final Dio _dio;

  Dio get rawDio => _dio;

  void updateBaseUrl(String? url) {
    ApiConfig.setRuntimeBaseUrl(url);
    _dio.options.baseUrl = ApiConfig.baseUrl;
  }

  Future<ApiResponse<T>> get<T>(
    String path, {
    Map<String, dynamic>? queryParameters,
    T Function(dynamic raw)? fromData,
    CancelToken? cancelToken,
  }) async {
    return _request(
      () => _dio.get<Map<String, dynamic>>(
        path,
        queryParameters: queryParameters,
        cancelToken: cancelToken,
      ),
      fromData: fromData,
    );
  }

  Future<ApiResponse<T>> post<T>(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    T Function(dynamic raw)? fromData,
    Options? options,
    CancelToken? cancelToken,
  }) async {
    return _request(
      () => _dio.post<Map<String, dynamic>>(
        path,
        data: data,
        queryParameters: queryParameters,
        options: options,
        cancelToken: cancelToken,
      ),
      fromData: fromData,
    );
  }

  Future<ApiResponse<T>> patch<T>(
    String path, {
    Object? data,
    T Function(dynamic raw)? fromData,
    CancelToken? cancelToken,
  }) async {
    return _request(
      () => _dio.patch<Map<String, dynamic>>(
        path,
        data: data,
        cancelToken: cancelToken,
      ),
      fromData: fromData,
    );
  }

  Future<ApiResponse<T>> delete<T>(
    String path, {
    T Function(dynamic raw)? fromData,
    CancelToken? cancelToken,
  }) async {
    return _request(
      () => _dio.delete<Map<String, dynamic>>(
        path,
        cancelToken: cancelToken,
      ),
      fromData: fromData,
    );
  }

  Future<ApiResponse<T>> _request<T>(
    Future<Response<Map<String, dynamic>>> Function() call, {
    T Function(dynamic raw)? fromData,
  }) async {
    try {
      final response = await call();
      final body = response.data ?? const <String, dynamic>{};
      return ApiResponse<T>.fromJson(body, fromData);
    } catch (error) {
      throw ErrorHandler.map(error);
    }
  }
}
