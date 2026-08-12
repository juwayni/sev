import 'dart:io';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:provider/provider.dart';
import 'package:sevgilim_app/main.dart'; // for navigatorKey
import 'package:sevgilim_app/models/api/dio_response.dart';
import 'package:sevgilim_app/providers/user_provider.dart';
import 'package:sevgilim_app/services/secure_storage_service.dart';

enum Method {
  GET,
  POST,
  PUT,
  DELETE,
}

/// Base URL of the Cloudflare Workers backend (see /backend). Replace
/// YOUR_SUBDOMAIN with your actual workers.dev subdomain after deploying,
/// or swap in a custom domain route.
const String apiBaseUrl = 'https://sevgilim-api.YOUR_SUBDOMAIN.workers.dev/';

class DioService {
  static final DioService _singleton = DioService._internal();
  late Dio _dio;
  bool _initialized = false;

  DioService._internal() {
    _dio = Dio(BaseOptions(
      baseUrl: apiBaseUrl,
      connectTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(seconds: 15),
      sendTimeout: const Duration(seconds: 15),
      headers: {
        'Content-Type': 'application/json; charset=UTF-8',
        'Accept': 'application/json',
      },
    ));
    _setupInterceptor();
    init();
  }

  factory DioService() {
    return _singleton;
  }

  Dio get dio => _dio;

  Future<void> init() async {
    try {
      if (_initialized) return;
      final SecureStorageService storage = SecureStorageService();
      final String? token = await storage.get('token');
      if (token != null && token.isNotEmpty) {
        _dio.options.headers['auth'] = 'Bearer $token';
      }
      _initialized = true;
    } catch (e) {
      debugPrint('DioService init hatasi: $e');
    }
  }

  void reset() {
    try {
      _dio.close(force: true);
    } catch (e) {
      debugPrint('Dio close hatası: $e');
    }
    _dio = Dio(BaseOptions(
      baseUrl: apiBaseUrl,
      connectTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(seconds: 15),
      sendTimeout: const Duration(seconds: 15),
      headers: {
        'Content-Type': 'application/json; charset=UTF-8',
        'Accept': 'application/json',
      },
    ));
    _initialized = false;
    _setupInterceptor();
  }

  void _setupInterceptor() {
    _dio.interceptors.add(InterceptorsWrapper(
      onRequest: (options, handler) async {
        if (!_initialized) {
          await init();
        }
        final SecureStorageService storage = SecureStorageService();
        final String? token = await storage.get('token');
        if (token != null && token.isNotEmpty) {
          options.headers['auth'] = 'Bearer $token';
        }
        return handler.next(options);
      },
      onError: (DioException error, handler) async {
        if (error.type == DioExceptionType.cancel) {
          return handler.next(error);
        }

        final options = error.requestOptions;
        int retryCount = options.extra['_retryCount'] ?? 0;

        final isNetworkError = error.type == DioExceptionType.connectionTimeout ||
            error.type == DioExceptionType.sendTimeout ||
            error.type == DioExceptionType.receiveTimeout ||
            error.error is SocketException;

        if (isNetworkError && retryCount < 2) {
          retryCount++;
          options.extra['_retryCount'] = retryCount;
          debugPrint('[DioService] Baglanti hatasi, retry yapiliyor ($retryCount)');
          await Future.delayed(const Duration(seconds: 2));
          try {
            final response = await _dio.fetch(options);
            return handler.resolve(response);
          } catch (e) {
            // let it propagate if retry fails
          }
        }
        return handler.next(error);
      },
    ));
  }

  Future<DioResponse> request(
    String path, {
    dynamic data,
    Method method = Method.GET,
    Map<String, dynamic>? queryParameters,
    CancelToken? cancelToken,
    Options? options,
  }) async {
    final String methodStr = method.toString().split('.').last;
    try {
      final response = await _dio.request(
        path,
        data: data,
        queryParameters: queryParameters,
        cancelToken: cancelToken,
        options: options?.copyWith(method: methodStr) ?? Options(method: methodStr),
      );

      final responseData = response.data;
      if (responseData is! Map<String, dynamic>) {
        return DioResponse(
          data: {},
          isSuccessful: false,
          statusCode: response.statusCode ?? 0,
          message: 'Error',
        );
      }

      final isSuccess = responseData['success'] == true;
      final int statusCode = response.statusCode ?? 200;
      final String message = responseData['message']?.toString() ?? 'Success';

      return DioResponse(
        data: responseData,
        isSuccessful: isSuccess,
        statusCode: statusCode,
        message: message,
      );
    } on DioException catch (e) {
      if (e.type == DioExceptionType.cancel) {
        return DioResponse(
          data: {},
          isSuccessful: false,
          statusCode: 0,
          message: 'Istek iptal edildi.',
        );
      }

      final context = navigatorKey.currentContext;
      if ((e.error is SocketException || e.type == DioExceptionType.connectionTimeout) && context != null) {
        Provider.of<UserProvider>(context, listen: false).checkInternet();
      }

      final response = e.response;
      final responseData = response?.data;
      final int statusCode = response?.statusCode ?? 0;

      if (responseData is Map<String, dynamic>) {
        if (statusCode == 422) {
          final String errMsg = responseData['detail']?.toString() ??
              responseData['msg']?.toString() ??
              responseData['message']?.toString() ??
              'Error';
          return DioResponse(
            data: responseData,
            isSuccessful: false,
            statusCode: 422,
            message: errMsg,
          );
        } else {
          final String errMsg = responseData['message']?.toString() ?? 'Error';
          return DioResponse(
            data: responseData,
            isSuccessful: false,
            statusCode: statusCode,
            message: errMsg,
          );
        }
      }

      return DioResponse(
        data: {},
        isSuccessful: false,
        statusCode: statusCode,
        message: 'Error',
      );
    } catch (e) {
      return DioResponse(
        data: {},
        isSuccessful: false,
        statusCode: 0,
        message: 'Exception: $e',
      );
    }
  }
}
