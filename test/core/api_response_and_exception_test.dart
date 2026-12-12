import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:dockrent_app/core/config/app_config.dart';
import 'package:dockrent_app/core/network/api_client.dart';
import 'package:dockrent_app/core/network/api_exception.dart';
import 'package:dockrent_app/core/network/api_response.dart';
import 'package:flutter_test/flutter_test.dart';

class _StubHttpClientAdapter implements HttpClientAdapter {
  RequestOptions? lastOptions;
  ResponseBody Function(RequestOptions options)? onFetch;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    lastOptions = options;
    if (onFetch != null) {
      return onFetch!(options);
    }
    return ResponseBody.fromString(
      jsonEncode({
        'success': true,
        'message': 'OK',
        'data': {'version': 'v1'},
      }),
      200,
      headers: {
        Headers.contentTypeHeader: ['application/json'],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  group('ApiResponse -', () {
    test('parses success, message, data, errors, and meta', () {
      final response = ApiResponse<List<String>>.fromJson(
        {
          'success': true,
          'message': 'Categories retrieved',
          'data': ['A', 'B'],
          'meta': {
            'current_page': 2,
            'last_page': 5,
            'per_page': 15,
            'total': 70,
          },
        },
        (raw) => (raw as List).map((e) => e.toString()).toList(),
      );

      expect(response.success, isTrue);
      expect(response.message, 'Categories retrieved');
      expect(response.data, ['A', 'B']);
      expect(response.meta?.currentPage, 2);
      expect(response.meta?.total, 70);
    });
  });

  group('ApiException -', () {
    Response<dynamic> makeResponse(int statusCode, Map<String, dynamic> data) {
      return Response(
        requestOptions: RequestOptions(path: '/test'),
        statusCode: statusCode,
        data: data,
      );
    }

    test('maps 401, 403, 404, 409, 422, and 500 safely', () {
      expect(
        ApiException.fromResponse(
            makeResponse(401, {'message': 'Unauthenticated.'})).statusCode,
        401,
      );
      expect(
        ApiException.fromResponse(makeResponse(403, {'message': 'Forbidden'}))
            .statusCode,
        403,
      );
      expect(
        ApiException.fromResponse(makeResponse(404, {'message': 'Not found'}))
            .statusCode,
        404,
      );
      expect(
        ApiException.fromResponse(makeResponse(409, {'message': 'Conflict'}))
            .statusCode,
        409,
      );

      final validationEx = ApiException.fromResponse(
        makeResponse(422, {
          'message': 'Validation failed',
          'errors': {
            'name': ['The name has already been taken.'],
          },
        }),
      );
      expect(validationEx.statusCode, 422);
      expect(
          validationEx.fieldError('name'), 'The name has already been taken.');

      final serverEx = ApiException.fromResponse(
        makeResponse(500, {'message': 'SQLSTATE[42S02] raw trace'}),
      );
      expect(serverEx.statusCode, 500);
      expect(
          serverEx.message, 'Server error occurred. Please try again later.');
    });

    test('maps timeout and connection errors', () {
      final timeoutEx = ApiException.fromDioException(
        DioException(
          requestOptions: RequestOptions(path: '/test'),
          type: DioExceptionType.connectionTimeout,
        ),
      );
      expect(timeoutEx.isTimeout, isTrue);

      final networkEx = ApiException.fromDioException(
        DioException(
          requestOptions: RequestOptions(path: '/test'),
          type: DioExceptionType.connectionError,
        ),
      );
      expect(networkEx.isNetworkError, isTrue);
    });
  });

  group('ApiClient -', () {
    test('dynamically attaches token and X-Company-Id only on protected routes',
        () async {
      String? token = 'token-1';
      int? companyId = 10;

      final client = ApiClient(
        config: AppConfig(baseUrl: 'http://127.0.0.1:8000/api/v1'),
        tokenProvider: () => token,
        companyIdProvider: () => companyId,
      );
      final adapter = _StubHttpClientAdapter();
      client.dio.httpClientAdapter = adapter;

      // Public route omits auth and company headers
      await client.get('/ping');
      expect(
          adapter.lastOptions?.headers.containsKey('Authorization'), isFalse);
      expect(adapter.lastOptions?.headers.containsKey('X-Company-Id'), isFalse);

      // Protected route attaches dynamic token and company ID
      await client.get('/masters/categories');
      expect(adapter.lastOptions?.headers['Authorization'], 'Bearer token-1');
      expect(adapter.lastOptions?.headers['X-Company-Id'], '10');

      // Updating token and company ID reflects on next request without recreating Dio
      token = 'token-2';
      companyId = 25;
      await client.get('/masters/units');
      expect(adapter.lastOptions?.headers['Authorization'], 'Bearer token-2');
      expect(adapter.lastOptions?.headers['X-Company-Id'], '25');
    });
  });
}
