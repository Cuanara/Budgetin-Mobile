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
    if (token != null &&
        token.isNotEmpty &&
        !options.path.contains('/refresh')) {
      options.headers['Authorization'] = 'Bearer $token';
    }
    handler.next(options);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) async {
    final statusCode = err.response?.statusCode;
    final path = err.requestOptions.path;
    final alreadyRetried = err.requestOptions.extra['__retried'] == true;

    final isAuthEndpoint =
        path.contains('/login') ||
        path.contains('/login-google') ||
        path.contains('/register') ||
        path.contains('/refresh');

    if (statusCode != 401 || isAuthEndpoint || alreadyRetried) {
      return handler.next(err);
    }

    String? newToken;

    if (_isRefreshing) {
      // Tunggu refresh yang sedang berjalan
      final completer = Completer<String?>();
      _waitQueue.add(completer.complete);
      newToken = await completer.future;

      if (newToken == null || newToken.isEmpty) return handler.next(err);
    } else {
      _isRefreshing = true;
      var temporaryError = false;
      try {
        newToken = await refreshToken();
      } on DioException {
        temporaryError = true;
        newToken = null;
      } catch (_) {
        newToken = null;
      } finally {
        _isRefreshing = false;
      }

      for (final cb in _waitQueue) {
        cb(newToken);
      }
      _waitQueue.clear();

      if (newToken == null || newToken.isEmpty) {
        if (!temporaryError) await _expireSession();
        return handler.next(err);
      }
    }

    // Ulangi request dengan token baru
    final retryOptions = err.requestOptions;
    retryOptions.headers['Authorization'] = 'Bearer $newToken';
    retryOptions.extra['__retried'] = true;

    try {
      final response = await dio.fetch(retryOptions);
      return handler.resolve(response);
    } on DioException catch (e) {
      if (e.response?.statusCode == 401) await _expireSession();
      return handler.next(e);
    }
  }

  Future<void> _expireSession() async {
    if (_isHandlingExpired) return;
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
