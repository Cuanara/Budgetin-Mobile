import 'package:dio/dio.dart';

import '../config/env.dart';
import 'api_logger_interceptor.dart';
import 'auth_interceptor.dart';

class DioClient {
  DioClient({
    String? token,
    Future<String?> Function()? onRefreshToken,
    required Future<void> Function() onClearSession,
    required void Function() onSessionExpired,
  }) {
    _token = token;
    _onRefreshToken = onRefreshToken;

    dio = Dio(
      BaseOptions(
        baseUrl: Env.baseUrl,
        connectTimeout: const Duration(seconds: 15),
        receiveTimeout: const Duration(seconds: 15),
        headers: {'Accept': 'application/json', 'X-Client-Platform': 'mobile'},
      ),
    );

    dio.interceptors.addAll([
      AuthInterceptor(
        dio: dio,
        getToken: () => _token,
        refreshToken: () async {
          final fn = _onRefreshToken;
          if (fn == null) return null;
          return fn();
        },
        clearSession: onClearSession,
        onSessionExpired: onSessionExpired,
      ),
      ApiLoggerInterceptor(),
    ]);
  }

  late final Dio dio;
  String? _token;
  Future<String?> Function()? _onRefreshToken;

  void setToken(String? token) => _token = token;
}
