import 'dart:async';

import 'package:dio/dio.dart';

class AuthInterceptor extends Interceptor {
  AuthInterceptor({
    required this.dio,
    required this.getToken,
    required this.refreshToken,
    required this.clearSession,
    required this.onSessionExpired,
  });

  final Dio dio;
  final String? Function() getToken;
  final Future<String?> Function() refreshToken;
  final Future<void> Function() clearSession;
  final void Function() onSessionExpired;

  bool _isRefreshing = false;
  bool _isHandlingExpired = false;
  final List<void Function(String? newToken)> _waitQueue = [];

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
    final alreadyRetried = err.requestOptions.extra['__retried'] == true;

    final isAuthEndpoint = path.contains('/login') ||
        path.contains('/login-google') ||
        path.contains('/register') ||
        path.contains('/refresh');

    if (statusCode == 401 && !isAuthEndpoint && !alreadyRetried) {
      if (_isRefreshing) {
        final completer = Completer<String?>();
        _waitQueue.add((token) => completer.complete(token));
        final newToken = await completer.future;

        if (newToken != null && newToken.isNotEmpty) {
          final retryOptions = err.requestOptions;
          retryOptions.headers['Authorization'] = 'Bearer $newToken';
          retryOptions.extra['__retried'] = true;
          try {
            final response = await dio.fetch(retryOptions);
            return handler.resolve(response);
          } catch (e) {
            return handler.next(err);
          }
        }
        return handler.next(err);
      }

      _isRefreshing = true;
      try {
        final newToken = await refreshToken();

        for (final cb in _waitQueue) {
          cb(newToken);
        }
        _waitQueue.clear();

        if (newToken != null && newToken.isNotEmpty) {
          final retryOptions = err.requestOptions;
          retryOptions.headers['Authorization'] = 'Bearer $newToken';
          retryOptions.extra['__retried'] = true;
          final response = await dio.fetch(retryOptions);
          return handler.resolve(response);
        }
      } catch (_) {
        for (final cb in _waitQueue) {
          cb(null);
        }
        _waitQueue.clear();
      } finally {
        _isRefreshing = false;
      }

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