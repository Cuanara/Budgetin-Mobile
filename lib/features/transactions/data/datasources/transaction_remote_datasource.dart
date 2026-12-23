import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';

import '../../../../core/config/api_endpoint.dart';
import '../../../../core/network/dio_error_mapper.dart';
import '../../../../core/utils/formatter.dart';
import '../../domain/entities/transaction_form_options.dart';
import '../../domain/entities/transaction_input.dart';
import '../models/recent_transaction_model.dart';

bool _parseWishlistFlag(dynamic value) {
  if (value is bool) return value;
  if (value is num) return value != 0;

  final text = value?.toString().trim().toLowerCase();
  return text == 'true' || text == '1';
}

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

  /// GET /api/transactions?per_page=...&page=...
  @override
  Future<List<RecentTransactionModel>> getRecent({
    int limit = 3,
    int page = 1,
  }) async {
    try {
      final response = await dio.get(
        ApiEndpoint.transactions,
        queryParameters: {'per_page': limit, if (page > 1) 'page': page},
      );

      final rows = _extractRows(response.data);

      return rows
          .map(
            (row) => RecentTransactionModel.fromJson(
              _normalizeTransactionMap(_toStringMap(row)),
            ),
          )
          .take(limit)
          .toList();
    } on DioException catch (e) {
      throw mapDioException(e);
    }
  }

  /// Mengambil seluruh transaksi dengan dukungan paginasi otomatis
  /// jika respons API menyertakan `last_page` / `meta.last_page`.
  @override
  Future<List<RecentTransactionModel>> getAll() async {
    const perPage = 200;
    try {
      final firstResponse = await dio.get(
        ApiEndpoint.transactions,
        queryParameters: {'per_page': perPage, 'page': 1},
      );

      final firstRows = _extractRows(firstResponse.data);
      if (firstRows.isNotEmpty) {
        debugPrint('🧾 [Transaction] data mentah: ${firstRows.first}');
      }

      final allModels = <RecentTransactionModel>[
        for (final row in firstRows)
          RecentTransactionModel.fromJson(
            _normalizeTransactionMap(_toStringMap(row)),
          ),
      ];

      final lastPage = _extractLastPage(firstResponse.data);
      for (var page = 2; page <= lastPage; page++) {
        final nextResponse = await dio.get(
          ApiEndpoint.transactions,
          queryParameters: {'per_page': perPage, 'page': page},
        );
        final nextRows = _extractRows(nextResponse.data);
        if (nextRows.isEmpty) break;

        for (final row in nextRows) {
          allModels.add(
            RecentTransactionModel.fromJson(
              _normalizeTransactionMap(_toStringMap(row)),
            ),
          );
        }
      }

      return allModels;
    } on DioException catch (e) {
      throw mapDioException(e);
    }
  }

  /// POST /api/transactions
  @override
  Future<void> create(TransactionInput input) async {
    try {
      final body = _toBody(input);

      debugPrint('📦 [Transaction] Request Body: $body');
      debugPrint(
        '🔍 sumber="${input.source}" wallet_id=${body['wallet_id']} '
        'savings_goal_id=${body['savings_goal_id']} '
        'category_id=${body['category_id']}',
      );

      await dio.post(ApiEndpoint.transactions, data: body);
    } on DioException catch (e) {
      throw mapDioException(e);
    }
  }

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
        dio.get<dynamic>(ApiEndpoint.wallets),
        dio.get<dynamic>(ApiEndpoint.categories),
        dio.get<dynamic>(ApiEndpoint.savingsGoals),
      ]);

      final wallets = _toOptions(
        _extractRows(responses[0].data, label: 'wallet'),
      );
      final goals = _toOptions(
        _extractRows(responses[2].data, label: 'tabungan'),
        includeWishlistFlag: true,
      );

      debugPrint(
        '👛 [Transaction] wallet dari API: '
        '${wallets.map((w) => '"${w.name}"=${w.id}').join(', ')}',
      );

      // Log sementara untuk mengecek kategori dari server.
      debugPrint('CATEGORIES: ${responses[1].data}', wrapWidth: 1024);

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

  Map<String, dynamic> _normalizeTransactionMap(Map<String, dynamic> raw) {
    final map = Map<String, dynamic>.from(raw);

    if (map['category'] == null) {
      final nestedAllocation = map['budget_allocation'] ?? map['allocation'];
      final nestedCategory =
          map['budget_category'] ??
          map['category_name'] ??
          map['categoryName'] ??
          (nestedAllocation is Map ? nestedAllocation['category'] : null);

      if (nestedCategory != null) {
        map['category'] = nestedCategory;
      }
    }

    // Judul bisa dikirim server dengan nama field lain.
    final text = [map['description'], map['title'], map['notes'], map['note']]
        .map((value) => value?.toString().trim() ?? '')
        .firstWhere((value) => value.isNotEmpty, orElse: () => '');

    if (text.isNotEmpty) {
      map['description'] = text;
    }

    return map;
  }

  int _extractLastPage(dynamic response) {
    final decoded = _decodeIfString(response);
    if (decoded is! Map) return 1;

    final meta = decoded['meta'];
    final data = decoded['data'];

    final candidates = [
      decoded['last_page'],
      if (meta is Map) meta['last_page'],
      if (data is Map) data['last_page'],
    ];

    for (final candidate in candidates) {
      if (candidate is int && candidate > 1) return candidate;
      final parsed = int.tryParse(candidate?.toString() ?? '');
      if (parsed != null && parsed > 1) return parsed;
    }

    return 1;
  }

  String _sourceToApiValue(String source) {
    final value = source.trim().toLowerCase();

    if (value == 'budget bulanan' || value == 'budget') return 'budget';
    if (value == 'tabungan' || value == 'savings') return 'savings';

    throw FormatException('Sumber transaksi tidak dikenal: $source');
  }

  Map<String, dynamic> _toBody(TransactionInput input) {
    final title = input.title.trim();
    final note = input.note?.trim();
    final walletId = input.walletId.trim();
    final savingsGoalId = input.savingsGoalId?.trim();
    final isSavingsGoalTx = savingsGoalId != null && savingsGoalId.isNotEmpty;

    if (walletId.isEmpty) {
      throw const FormatException('Pilih wallet terlebih dahulu.');
    }

    final description = (note != null && note.isNotEmpty)
        ? '$title\n$note'
        : title;

    return {
      'category_id': input.categoryId.trim(),
      'wallet_id': walletId,
      'source': _sourceToApiValue(input.source),
      if (isSavingsGoalTx) 'savings_goal_id': savingsGoalId,
      'type': input.kind == TransactionKind.income ? 'income' : 'expense',
      'amount': input.amount,
      'transaction_date': Formatter.ymd(input.date),
      'description': description,
    };
  }

  List<FormOption> _toOptions(
    List<dynamic> rows, {
    bool includeWishlistFlag = false,
  }) {
    return [
      for (final row in rows)
        if (row is Map && row['id'] != null)
          FormOption(
            id: row['id'].toString(),
            name: row['name']?.toString() ?? '-',
            isWishlist:
                includeWishlistFlag && _parseWishlistFlag(row['is_wishlist']),
          ),
    ];
  }

  List<dynamic> _extractRows(dynamic response, {String label = 'transaksi'}) {
    var value = _decodeIfString(response);

    if (value is Map) {
      value = _decodeIfString(value['data']);
    }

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