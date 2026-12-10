import 'package:dartz/dartz.dart' show Either, Left, Right;
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import 'exceptions.dart';
import 'failure.dart';

Future<Either<Failure, T>> guardCall<T>(
  Future<T> Function() action,
) async {
  try {
    return Right(await action());
  } on NetworkException catch (e) {
    return Left(NetworkFailure(e.message));
  } on ServerException catch (e) {
    return Left(
      ServerFailure(
        e.message,
        statusCode: e.statusCode,
        fieldErrors: e.fieldErrors,
      ),
    );
  } on DioException catch (e) {
    final statusCode = e.response?.statusCode;

    // Sesi kadaluarsa atau token tidak valid.
    if (statusCode == 401) {
      return Left<Failure, T>(
        ServerFailure(
          'Sesi berakhir, silakan login kembali.',
          statusCode: statusCode,
        ),
      );
    }

    if (e.type == DioExceptionType.cancel) {
      return Left<Failure, T>(const CancelledFailure());
    }

    // Error koneksi biasanya tidak memiliki HTTP response.
    if (e.response == null) {
      return Left<Failure, T>(
        const NetworkFailure(
          'Tidak dapat terhubung ke server. Periksa koneksi internet lalu coba lagi.',
        ),
      );
    }

    final message = _extractServerMessage(e.response?.data) ??
        _fallbackMessage(statusCode);

    return Left<Failure, T>(
      ServerFailure(
        message,
        statusCode: statusCode,
        fieldErrors: _extractFieldErrors(e.response?.data),
      ),
    );
  } catch (e, s) {
    debugPrint('❌ Error tidak terduga pada guardCall: $e\n$s');
    return Left(
      const UnexpectedFailure('Terjadi kesalahan tak terduga.'),
    );
  }
}

String? _extractServerMessage(dynamic payload) {
  if (payload is! Map) return null;

  for (final key in const ['message', 'error', 'detail']) {
    final value = payload[key];

    if (value is String && value.trim().isNotEmpty) {
      return value.trim();
    }
  }

  return null;
}

Map<String, List<String>>? _extractFieldErrors(dynamic payload) {
  if (payload is! Map) return null;

  final rawErrors = payload['errors'] ??
      payload['field_errors'] ??
      payload['fieldErrors'];

  if (rawErrors is! Map) return null;

  final result = <String, List<String>>{};

  rawErrors.forEach((dynamic key, dynamic value) {
    final values = value is List
        ? value
        : value == null
            ? <dynamic>[]
            : <dynamic>[value];

    final messages = values
        .map((item) => item.toString().trim())
        .where((message) => message.isNotEmpty)
        .toList();

    if (messages.isNotEmpty) {
      result[key.toString()] = messages;
    }
  });

  return result.isEmpty ? null : result;
}

String _fallbackMessage(int? statusCode) {
  switch (statusCode) {
    case 400:
      return 'Permintaan tidak valid.';
    case 403:
      return 'Kamu tidak memiliki izin untuk melakukan aksi ini.';
    case 404:
      return 'Data tidak ditemukan.';
    case 422:
      return 'Data yang dikirim tidak valid.';
    case 429:
      return 'Terlalu banyak permintaan. Coba lagi sebentar.';
    default:
      return statusCode == null
          ? 'Terjadi kesalahan saat menghubungi server.'
          : 'Permintaan gagal (HTTP $statusCode).';
  }
}