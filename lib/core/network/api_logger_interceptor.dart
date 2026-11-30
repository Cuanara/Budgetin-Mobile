import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

/// Mencetak hasil setiap request ke konsol (hanya di mode debug).
class ApiLoggerInterceptor extends Interceptor {
  static const _startKey = '_api_log_start';

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    options.extra[_startKey] = DateTime.now().millisecondsSinceEpoch;
    handler.next(options);
  }

  @override
  void onResponse(Response response, ResponseInterceptorHandler handler) {
    if (kDebugMode) {
      final o = response.requestOptions;
      debugPrint(
        '✅ Berhasil pada ${_label(o)} → ${response.statusCode} (${_elapsed(o)})',
      );
    }
    handler.next(response);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    if (kDebugMode) {
      final o = err.requestOptions;
      debugPrint(
        '❌ Error pada ${_label(o)} (${_elapsed(o)})\n   karena: ${_reason(err)}',
      );
    }
    handler.next(err);
  }

  String _label(RequestOptions o) {
    final uri = o.uri;
    final query = uri.hasQuery ? '?${uri.query}' : '';
    return '${o.method} ${uri.path}$query';
  }

  String _elapsed(RequestOptions o) {
    final start = o.extra[_startKey];
    if (start is! int) return '-';
    return '${DateTime.now().millisecondsSinceEpoch - start} ms';
  }

  String _reason(DioException e) {
    switch (e.type) {
      case DioExceptionType.connectionTimeout:
        return 'timeout saat menyambung ke server';
      case DioExceptionType.sendTimeout:
        return 'timeout saat mengirim data';
      case DioExceptionType.receiveTimeout:
        return 'timeout menunggu balasan server';
      case DioExceptionType.transformTimeout:
        return 'timeout saat memproses data balasan';
      case DioExceptionType.connectionError:
        return 'tidak bisa terhubung ke server (cek BASE_URL dan pastikan php artisan serve jalan)';
      case DioExceptionType.cancel:
        return 'request dibatalkan';
      case DioExceptionType.badCertificate:
        return 'sertifikat server tidak valid';
      case DioExceptionType.badResponse:
        return _badResponseReason(e.response);
      default:
        return e.error?.toString() ?? 'kesalahan tidak diketahui';
    }
  }

  String _badResponseReason(Response? res) {
    final code = res?.statusCode;
    final data = res?.data;
    var message = '';

    if (data is Map) {
      message = data['message']?.toString() ?? '';
      final errors = data['errors'];
      if (errors is Map && errors.isNotEmpty) {
        final detail = errors.entries
            .map(
              (e) =>
                  '${e.key}: ${e.value is List ? (e.value as List).join(", ") : e.value}',
            )
            .join(' | ');
        message = message.isEmpty ? detail : '$message → $detail';
      }
    }

    final hint = switch (code) {
      401 => 'belum login / token kedaluwarsa',
      403 => 'tidak punya akses',
      404 => 'endpoint atau data tidak ditemukan',
      422 => 'data yang dikirim tidak valid',
      500 => 'error di server, cek storage/logs/laravel.log',
      _ => null,
    };

    final parts = [
      if (code != null) '$code',
      if (message.isNotEmpty) message,
      if (hint != null) '($hint)',
    ];
    return parts.isEmpty ? 'respons error dari server' : parts.join(' ');
  }
}
