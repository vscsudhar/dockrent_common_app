import 'package:dio/dio.dart';

class ApiException implements Exception {
  final int? statusCode;
  final String message;
  final Map<String, List<String>> errors;
  final bool isNetworkError;
  final bool isTimeout;

  const ApiException({
    this.statusCode,
    required this.message,
    this.errors = const {},
    this.isNetworkError = false,
    this.isTimeout = false,
  });

  String? fieldError(String field) {
    final fieldErrors = errors[field];
    if (fieldErrors == null || fieldErrors.isEmpty) {
      return null;
    }
    return fieldErrors.first;
  }

  factory ApiException.fromDioException(DioException error) {
    switch (error.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
      case DioExceptionType.transformTimeout:
        return const ApiException(
          message:
              'Request timed out. Please check your connection and try again.',
          isTimeout: true,
        );
      case DioExceptionType.connectionError:
        return const ApiException(
          message:
              'Unable to connect to the server. Please check your network.',
          isNetworkError: true,
        );
      case DioExceptionType.cancel:
        return const ApiException(
          message: 'Request was cancelled.',
        );
      case DioExceptionType.badCertificate:
        return const ApiException(
          message: 'Secure connection failed.',
          isNetworkError: true,
        );
      case DioExceptionType.badResponse:
      case DioExceptionType.unknown:
        return ApiException.fromResponse(error.response);
    }
  }

  factory ApiException.fromResponse(Response<dynamic>? response) {
    if (response == null) {
      return const ApiException(
        message: 'Unexpected network error occurred.',
        isNetworkError: true,
      );
    }

    final statusCode = response.statusCode;
    final data = response.data;
    String? serverMessage;
    Map<String, List<String>> parsedErrors = const {};

    if (data is Map<String, dynamic>) {
      final rawMessage = data['message'];
      if (rawMessage is String && rawMessage.trim().isNotEmpty) {
        serverMessage = rawMessage.trim();
      }

      final rawErrors = data['errors'];
      if (rawErrors is Map<String, dynamic>) {
        parsedErrors = rawErrors.map(
          (key, value) => MapEntry(
            key,
            value is List
                ? value.map((e) => e.toString()).toList()
                : [value.toString()],
          ),
        );
      }
    }

    if (statusCode != null && statusCode >= 500) {
      return ApiException(
        statusCode: statusCode,
        message: 'Server error occurred. Please try again later.',
      );
    }

    final fallbackMessage = switch (statusCode) {
      401 => 'Authentication required. Please sign in again.',
      403 => 'You do not have permission to perform this action.',
      404 => 'The requested resource was not found.',
      409 => 'Action conflicts with existing data.',
      422 => 'Please check the highlighted form errors.',
      _ => 'Request failed. Please try again.',
    };

    return ApiException(
      statusCode: statusCode,
      message: serverMessage ?? fallbackMessage,
      errors: parsedErrors,
    );
  }

  @override
  String toString() => 'ApiException($statusCode): $message';
}
