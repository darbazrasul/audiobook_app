import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../config/app_config.dart';
import 'local_api_interceptor.dart';

/// Named Dio instances registered in the service locator.
abstract final class DioInstance {
  /// JSON API client (catalog). Served locally by default.
  static const String api = 'api';

  /// Raw file transfer client (audio downloads). Always hits the network.
  static const String transfer = 'transfer';
}

abstract final class DioFactory {
  static Dio createApiClient({bool useLocalApi = AppConfig.useLocalApi}) {
    final dio = Dio(
      BaseOptions(
        baseUrl: AppConfig.apiBaseUrl,
        connectTimeout: AppConfig.connectTimeout,
        receiveTimeout: AppConfig.receiveTimeout,
        responseType: ResponseType.json,
        headers: const {'Accept': 'application/json'},
      ),
    );

    if (useLocalApi) dio.interceptors.add(LocalApiInterceptor());
    if (kDebugMode) {
      dio.interceptors.add(
        LogInterceptor(
          requestBody: false,
          responseBody: false,
          logPrint: (line) => debugPrint('[api] $line'),
        ),
      );
    }
    return dio;
  }

  static Dio createTransferClient() {
    return Dio(
      BaseOptions(
        connectTimeout: AppConfig.connectTimeout,
        // Audio files are large; only fail if the stream stalls.
        receiveTimeout: const Duration(minutes: 2),
        followRedirects: true,
        maxRedirects: 5,
      ),
    );
  }
}
