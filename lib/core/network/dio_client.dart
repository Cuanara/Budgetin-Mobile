import 'package:dio/dio.dart';
import '../config/env.dart';
import 'api_logger_interceptor.dart';

class DioClient {
  DioClient({String? token}) {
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
      InterceptorsWrapper(
        onRequest: (options, handler) {
          final t = _token;
          if (t != null && t.isNotEmpty) {
            options.headers['Authorization'] = 'Bearer $t';
          }
          handler.next(options);
        },
      ),
      ApiLoggerInterceptor(),
    ]);
  }

  late final Dio dio;
  String? _token;

  void setToken(String? token) => _token = token;
}