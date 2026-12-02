import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/utils/formatter.dart';
import '../../domain/entities/transaction_input.dart';
import '../models/recent_transaction_model.dart';
import 'transaction_remote_datasource.dart';

/// Transaksi disimpan permanen di perangkat (SharedPreferences).
/// Dipakai selama slicing, sampai endpoint backend siap.
class TransactionLocalDataSource implements TransactionRemoteDataSource {
  TransactionLocalDataSource(this.prefs);

  final SharedPreferences prefs;

  static const _key = 'local_transactions';

  List<RecentTransactionModel> _read() {
    final raw = prefs.getString(_key);

    // Pertama kali dijalankan: isi dengan data awal
    if (raw == null) {
      final seed = _seed();
      _write(seed);
      debugPrint('ℹ️ [LOCAL] data awal (seed) dibuat: ${seed.length} transaksi');
      return seed;
    }

    final list = jsonDecode(raw) as List<dynamic>;
    return list
        .map((e) => RecentTransactionModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<void> _write(List<RecentTransactionModel> items) async {
    final raw = jsonEncode(items.map((e) => e.toJson()).toList());
    await prefs.setString(_key, raw);
  }

  List<RecentTransactionModel> _seed() => const [
        RecentTransactionModel(
          id: '1',
          description: 'Beli Boba',
          amount: 15000,
          isIncome: false,
          transactionDate: '2026-11-29',
        ),
        RecentTransactionModel(
          id: '2',
          description: 'Bonus Januari',
          amount: 100000,
          isIncome: true,
          transactionDate: '2026-11-28',
        ),
        RecentTransactionModel(
          id: '3',
          description: 'Makan Siang',
          amount: 25000,
          isIncome: false,
          transactionDate: '2026-11-27',
        ),
      ];

  @override
  Future<List<RecentTransactionModel>> getRecent({int limit = 3}) async {
    await Future<void>.delayed(const Duration(milliseconds: 200));
    final items = _read().take(limit).toList();
    debugPrint('✅ [LOCAL] getRecent: ${items.length} transaksi dimuat');
    return items;
  }

  @override
  Future<void> create(TransactionInput input) async {
    await Future<void>.delayed(const Duration(milliseconds: 200));
    final items = _read();
    items.insert(
      0,
      RecentTransactionModel(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        description: input.title,
        amount: input.amount,
        isIncome: input.kind == TransactionKind.income,
        transactionDate: Formatter.ymd(input.date),
      ),
    );
    await _write(items);
    debugPrint(
      '✅ [LOCAL] create berhasil: "${input.title}" Rp${input.amount} '
      '(total tersimpan: ${items.length})',
    );
  }

  /// Opsional: mengosongkan data (misal untuk tombol debug).
  Future<void> reset() async {
    await prefs.remove(_key);
    debugPrint('🗑️ [LOCAL] data transaksi direset');
  }
}