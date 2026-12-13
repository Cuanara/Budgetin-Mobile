import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';

import '../../../../core/config/api_endpoint.dart';
import '../../../../core/network/dio_error_mapper.dart';
import '../../../../core/utils/formatter.dart';
import '../../domain/entities/transaction_form_options.dart';
import '../../domain/entities/transaction_input.dart';
import '../models/recent_transaction_model.dart';

abstract class TransactionRemoteDataSource {
  Future<List<RecentTransactionModel>> getRecent({int limit = 3});

  Future<List<RecentTransactionModel>> getAll();

  Future<void> create(TransactionInput input);

  Future<void> delete(String id);

  /// Wallet + tujuan tabungan + kategori untuk form tambah transaksi.
  Future<TransactionFormOptions> getFormOptions();
}

class TransactionRemoteDataSourceImpl implements TransactionRemoteDataSource {
  TransactionRemoteDataSourceImpl(this.dio);

  final Dio dio;

  // Dipakai langsung di sini. Kalau mau, pindahkan ke ApiEndpoint.
  static const _walletsPath = '/wallets';
  static const _categoriesPath = '/categories';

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
      final body = _toBody(input);

      debugPrint('📦 [Transaction] Request Body: $body');
      debugPrint('🔍 category_id: ${body['category_id']}');
      debugPrint('🔍 wallet_id: ${body['wallet_id']}');

      await dio.post(ApiEndpoint.transactions, data: body);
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

  /// GET /api/wallets, GET /api/categories, GET /api/savings-goals
  /// dipanggil bersamaan.
  @override
  Future<TransactionFormOptions> getFormOptions() async {
    try {
      final responses = await Future.wait([
        dio.get<dynamic>(_walletsPath),
        dio.get<dynamic>(_categoriesPath),
        dio.get<dynamic>(ApiEndpoint.savingsGoals),
      ]);

      final wallets = _toOptions(_extractRows(responses[0].data, label: 'wallet'));
      final goals = _toOptions(
        _extractRows(responses[2].data, label: 'tabungan'),
      );

      final categories = _extractRows(
        responses[1].data,
        label: 'kategori',
      ).map(_toStringMap).toList();

      List<FormOption> byType(String type) => _toOptions(
            categories.where((c) => c['type']?.toString() == type).toList(),
          );

      return TransactionFormOptions(
        wallets: wallets,
        savingsGoals: goals,
        incomeCategories: byType('income'),
        expenseCategories: byType('expense'),
      );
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
        'savings_goal_id': savingPlanId,
      'type': input.kind == TransactionKind.income ? 'income' : 'expense',
      'amount': input.amount,
      'transaction_date': Formatter.ymd(input.date),
      'description': input.title.trim(),
      if (note != null && note.isNotEmpty) 'notes': note,
    };
  }

  List<FormOption> _toOptions(List<dynamic> rows) {
    return [
      for (final row in rows)
        if (row is Map && row['id'] != null)
          FormOption(
            id: row['id'].toString(),
            name: row['name']?.toString() ?? '-',
          ),
    ];
  }

  List<dynamic> _extractRows(dynamic response, {String label = 'transaksi'}) {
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
      'Respons GET $label bukan daftar JSON. '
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