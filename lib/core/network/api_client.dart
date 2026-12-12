import 'dart:async';

import 'package:dio/dio.dart';
import 'package:dockrent_app/core/config/app_config.dart';
import 'package:dockrent_app/core/network/api_exception.dart';
import 'package:dockrent_app/core/network/api_response.dart';
import 'package:dockrent_app/core/storage/preferences_service.dart';
import 'package:dockrent_app/core/storage/secure_storage_service.dart';
import 'package:flutter/foundation.dart';
import 'package:pretty_dio_logger/pretty_dio_logger.dart';

typedef TokenProvider = FutureOr<String?> Function();
typedef CompanyIdProvider = FutureOr<int?> Function();
typedef UnauthorizedCallback = Future<void> Function();

class ApiClient {
  static const Set<String> _publicPaths = {
    '/ping',
    '/auth/login',
  };

  final Dio _dio;
  final TokenProvider _tokenProvider;
  final CompanyIdProvider _companyIdProvider;
  UnauthorizedCallback? onUnauthorized;

  ApiClient({
    AppConfig? config,
    SecureStorageService? secureStorage,
    PreferencesService? preferences,
    TokenProvider? tokenProvider,
    CompanyIdProvider? companyIdProvider,
    this.onUnauthorized,
    Dio? dio,
  })  : _tokenProvider = tokenProvider ??
            (() => (secureStorage ?? SecureStorageService()).readToken()),
        _companyIdProvider = companyIdProvider ??
            (() => (preferences ?? PreferencesService()).readLastCompanyId()),
        _dio = dio ??
            Dio(
              BaseOptions(
                baseUrl: (config ?? AppConfig()).baseUrl,
                connectTimeout: (config ?? AppConfig()).connectTimeout,
                receiveTimeout: (config ?? AppConfig()).receiveTimeout,
                headers: const {
                  'Accept': 'application/json',
                  'Content-Type': 'application/json',
                },
              ),
            ) {
    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          final normalizedPath = _normalizePath(options.path);
          final isPublic = _publicPaths.contains(normalizedPath) ||
              options.extra['isPublic'] == true;

          if (!isPublic) {
            final token = await _tokenProvider();
            if (token != null && token.isNotEmpty) {
              options.headers['Authorization'] = 'Bearer $token';
            }

            final requiresCompany = options.extra['requiresCompany'] != false;
            if (requiresCompany) {
              final companyId = await _companyIdProvider();
              if (companyId != null) {
                options.headers['X-Company-Id'] = companyId.toString();
              }
            }
          }

          handler.next(options);
        },
        onError: (error, handler) async {
          final statusCode = error.response?.statusCode;
          final normalizedPath = _normalizePath(error.requestOptions.path);
          final isPublic = _publicPaths.contains(normalizedPath) ||
              error.requestOptions.extra['isPublic'] == true;

          if (statusCode == 401 && !isPublic && onUnauthorized != null) {
            await onUnauthorized!();
          }

          handler.next(error);
        },
      ),
    );

    if (kDebugMode) {
      _dio.interceptors.add(
        PrettyDioLogger(
          requestHeader: true,
          requestBody: true,
          responseHeader: false,
          responseBody: true,
          error: true,
          compact: true,
        ),
      );
    }
  }

  Dio get dio => _dio;

  Future<ApiResponse<T>> get<T>(
    String path, {
    Map<String, dynamic>? queryParameters,
    Options? options,
    T Function(dynamic rawData)? dataParser,
  }) {
    return _request(
      () => _dio.get<dynamic>(
        path,
        queryParameters: queryParameters,
        options: options,
      ),
      dataParser: dataParser,
    );
  }

  Future<ApiResponse<T>> post<T>(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
    ProgressCallback? onSendProgress,
    T Function(dynamic rawData)? dataParser,
  }) {
    return _request(
      () => _dio.post<dynamic>(
        path,
        data: data,
        queryParameters: queryParameters,
        options: options,
        onSendProgress: onSendProgress,
      ),
      dataParser: dataParser,
    );
  }

  Future<ApiResponse<T>> put<T>(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
    T Function(dynamic rawData)? dataParser,
  }) {
    return _request(
      () => _dio.put<dynamic>(
        path,
        data: data,
        queryParameters: queryParameters,
        options: options,
      ),
      dataParser: dataParser,
    );
  }

  Future<ApiResponse<T>> patch<T>(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
    T Function(dynamic rawData)? dataParser,
  }) {
    return _request(
      () => _dio.patch<dynamic>(
        path,
        data: data,
        queryParameters: queryParameters,
        options: options,
      ),
      dataParser: dataParser,
    );
  }

  Future<ApiResponse<T>> delete<T>(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
    T Function(dynamic rawData)? dataParser,
  }) {
    return _request(
      () => _dio.delete<dynamic>(
        path,
        data: data,
        queryParameters: queryParameters,
        options: options,
      ),
      dataParser: dataParser,
    );
  }

  Future<ApiResponse<T>> _request<T>(
    Future<Response<dynamic>> Function() call, {
    T Function(dynamic rawData)? dataParser,
  }) async {
    try {
      final response = await call();
      final body = response.data;

      if (body is Map<String, dynamic>) {
        return ApiResponse<T>.fromJson(body, dataParser);
      }

      return ApiResponse<T>(
        success: true,
        message: 'Success',
        data:
            dataParser != null && body != null ? dataParser(body) : body as T?,
      );
    } on DioException catch (error) {
      throw ApiException.fromDioException(error);
    }
  }

  String _normalizePath(String path) {
    final withoutQuery = path.split('?').first;
    return withoutQuery.startsWith('/') ? withoutQuery : '/$withoutQuery';
  }
}
