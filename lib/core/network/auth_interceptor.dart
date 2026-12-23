import 'package:dio/dio.dart';

class AuthInterceptor extends Interceptor {
  AuthInterceptor({
    required this.getToken,
    required this.clearSession,
    required this.onSessionExpired,
  });

  final String? Function() getToken;
  final Future<void> Function() clearSession;
  final void Function() onSessionExpired;

  bool _isHandlingExpired = false;

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    final token = getToken();
    if (token != null && token.isNotEmpty) {
      options.headers['Authorization'] = 'Bearer $token';
    }
    handler.next(options);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) async {
    final statusCode = err.response?.statusCode;
    final path = err.requestOptions.path;

    final isAuthEndpoint = path.contains('/login') ||
        path.contains('/login-google') ||
        path.contains('/register');

    if (statusCode == 401 && !isAuthEndpoint) {
      if (!_isHandlingExpired) {
        _isHandlingExpired = true;
        try {
          await clearSession();
          onSessionExpired();
        } finally {
          Future.delayed(const Duration(seconds: 2), () {
            _isHandlingExpired = false;
          });
        }
      }
    }

    handler.next(err);
  }
}