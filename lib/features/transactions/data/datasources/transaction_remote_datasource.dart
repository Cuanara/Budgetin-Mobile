import 'dart:convert';

import 'package:dio/dio.dart';

import '../../../../core/config/api_endpoint.dart';
import '../../../../core/network/dio_error_mapper.dart';
import '../../../../core/utils/formatter.dart';
import '../../domain/entities/transaction_input.dart';
import '../models/recent_transaction_model.dart';

abstract class TransactionRemoteDataSource {
  Future<List<RecentTransactionModel>> getRecent({int limit = 3});

  Future<List<RecentTransactionModel>> getAll();

  Future<void> create(TransactionInput input);

  Future<void> delete(String id);
}

class TransactionRemoteDataSourceImpl implements TransactionRemoteDataSource {
  TransactionRemoteDataSourceImpl(this.dio);

  final Dio dio;

  /// GET /api/transactions?per_page=...
  @override
  Future<List<RecentTransactionModel>> getRecent({int limit = 3}) async {
    try {
      final response = await dio.get(
        ApiEndpoint.transactions,
        queryParameters: {'per_page': limit},
      );

      final rows = _extractRows(response.data);

      return rows
          .map((row) => RecentTransactionModel.fromJson(_toStringMap(row)))
          .take(limit)
          .toList();
    } on DioException catch (e) {
      throw mapDioException(e);
    }
  }

  /// Mengambil hingga 200 transaksi dari satu request.
  /// Jika API membatasi jumlah per halaman, riwayat perlu mengambil halaman
  /// berikutnya juga.
  @override
  Future<List<RecentTransactionModel>> getAll() {
    return getRecent(limit: 200);
  }

  /// POST /api/transactions
  @override
  Future<void> create(TransactionInput input) async {
    try {
      await dio.post(ApiEndpoint.transactions, data: _toBody(input));
    } on DioException catch (e) {
      throw mapDioException(e);
    }
  }

  /// Gunakan hanya jika endpoint DELETE memang tersedia di API.
  @override
  Future<void> delete(String id) async {
    try {
      await dio.delete('${ApiEndpoint.transactions}/$id');
    } on DioException catch (e) {
      throw mapDioException(e);
    }
  }

  Map<String, dynamic> _toBody(TransactionInput input) {
    final note = input.note?.trim();
    final savingPlanId = input.savingsGoalId?.trim();

    return {
      'category_id': input.categoryId.trim(),
      'wallet_id': input.walletId.trim(),
      if (savingPlanId != null && savingPlanId.isNotEmpty)
        'saving_plan_id': savingPlanId,
      'type': input.kind == TransactionKind.income ? 'income' : 'expense',
      'amount': input.amount,
      'transaction_date': Formatter.ymd(input.date),
      'description': input.title.trim(),
      if (note != null && note.isNotEmpty) 'notes': note,
    };
  }

  List<dynamic> _extractRows(dynamic response) {
    var value = _decodeIfString(response);

    // Format umum API: {"data": [...]}
    if (value is Map) {
      value = _decodeIfString(value['data']);
    }

    // Dukungan untuk pagination Laravel: {"data": {"data": [...]}}
    if (value is Map) {
      value = _decodeIfString(value['data']);
    }

    if (value is List) {
      return value;
    }

    throw FormatException(
      'Respons GET transaksi bukan daftar JSON. '
      'Tipe data: ${value.runtimeType}',
    );
  }

  dynamic _decodeIfString(dynamic value) {
    var result = value;

    // Mendukung respons JSON biasa maupun JSON yang ter-encode dua kali.
    for (var i = 0; i < 2 && result is String; i++) {
      try {
        result = jsonDecode(result.trim());
      } on FormatException {
        return result;
      }
    }

    return result;
  }

  Map<String, dynamic> _toStringMap(dynamic value) {
    if (value is Map<String, dynamic>) {
      return value;
    }

    if (value is Map) {
      return Map<String, dynamic>.from(value);
    }

    throw FormatException(
      'Item transaksi bukan objek JSON: ${value.runtimeType}',
    );
  }
}
