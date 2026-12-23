import 'package:dio/dio.dart';
import '../config/env.dart';
import 'api_logger_interceptor.dart';
import 'auth_interceptor.dart';

class DioClient {
  DioClient({
    String? token,
    required Future<void> Function() onClearSession,
    required void Function() onSessionExpired,
  }) {
    _token = token;

    dio = Dio(
      BaseOptions(
        baseUrl: Env.baseUrl,
        connectTimeout: const Duration(seconds: 15),
        receiveTimeout: const Duration(seconds: 15),
        headers: {'Accept': 'application/json'},
      ),
    );

    dio.interceptors.addAll([
      AuthInterceptor(
        getToken: () => _token,
        clearSession: onClearSession,
        onSessionExpired: onSessionExpired,
      ),
      ApiLoggerInterceptor(),
    ]);
  }

  late final Dio dio;
  String? _token;

  void setToken(String? token) => _token = token;
}