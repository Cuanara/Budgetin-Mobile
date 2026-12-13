import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/utils/formatter.dart';
import '../../domain/entities/transaction_form_options.dart';
import '../../domain/entities/transaction_input.dart';
import '../models/recent_transaction_model.dart';
import 'transaction_remote_datasource.dart';

/// Transaksi disimpan permanen di perangkat (SharedPreferences).
class TransactionLocalDataSource implements TransactionRemoteDataSource {
  TransactionLocalDataSource(this.prefs);

  final SharedPreferences prefs;

  static const _key = 'local_transactions_v2';

  List<RecentTransactionModel> _read() {
    final raw = prefs.getString(_key);
    if (raw == null) {
      final seed = _seed();
      _write(seed);
      debugPrint('ℹ️ [LOCAL] data awal transaksi dibuat: ${seed.length}');
      return seed;
    }
    final list = jsonDecode(raw) as List<dynamic>;
    return list
        .map((e) => RecentTransactionModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<void> _write(List<RecentTransactionModel> items) async {
    await prefs.setString(
      _key,
      jsonEncode(items.map((e) => e.toJson()).toList()),
    );
  }

  /// Terbaru di atas: urut tanggal transaksi, lalu waktu dicatat.
  List<RecentTransactionModel> _sorted(List<RecentTransactionModel> items) {
    final l = [...items];
    l.sort((a, b) {
      final byDate = (b.transactionDate ?? '').compareTo(a.transactionDate ?? '');
      if (byDate != 0) return byDate;
      return (b.createdAt ?? '').compareTo(a.createdAt ?? '');
    });
    return l;
  }

  List<RecentTransactionModel> _seed() {
    String day(int ago) {
      final t = DateTime.now().subtract(Duration(days: ago));
      return DateTime(t.year, t.month, t.day).toIso8601String().substring(0, 10);
    }

    String at(int ago, int minutes) => DateTime.now()
        .subtract(Duration(days: ago, minutes: minutes))
        .toIso8601String();

    RecentTransactionModel tx(
      String id,
      String title,
      int amount,
      bool income,
      String category,
      int ago, {
      String? note,
    }) =>
        RecentTransactionModel(
          id: id,
          description: title,
          amount: amount,
          isIncome: income,
          transactionDate: day(ago),
          category: category,
          note: note,
          createdAt: at(ago, int.parse(id) * 7),
        );

    return [
      tx('1', 'Makan siang', 45000, false, 'Makan', 0,
          note: 'Makan siang bareng temen'),
      tx('2', 'Uang saku dari ayah', 150000, true, 'Uang saku', 0),
      tx('3', 'Makan malam', 32000, false, 'Makan', 1),
      tx('4', 'Gaji bulanan', 6000000, true, 'Gaji', 2),
      tx('5', 'Sarapan', 18000, false, 'Makan', 2),
      tx('6', 'Bonus', 650000, true, 'Bonus', 3),
      tx('7', 'Bensin motor', 30000, false, 'Transportasi', 3),
      tx('8', 'Nonton Bioskop', 50000, false, 'Hiburan', 4),
      tx('9', 'Kebutuhan', 130000, false, 'Beli skincare', 5),
    ];
  }

  @override
  Future<List<RecentTransactionModel>> getRecent({int limit = 3}) async {
    await Future<void>.delayed(const Duration(milliseconds: 200));
    final items = _sorted(_read()).take(limit).toList();
    debugPrint('✅ [LOCAL] getRecent: ${items.length} transaksi');
    return items;
  }

  @override
  Future<List<RecentTransactionModel>> getAll() async {
    await Future<void>.delayed(const Duration(milliseconds: 200));
    final items = _sorted(_read());
    debugPrint('✅ [LOCAL] getAll: ${items.length} transaksi');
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
        category: input.category,
        note: input.note,
        createdAt: DateTime.now().toIso8601String(),
      ),
    );
    await _write(items);
    debugPrint(
      '✅ [LOCAL] create: "${input.title}" Rp${input.amount} (total: ${items.length})',
    );
  }

  @override
  Future<void> delete(String id) async {
    await Future<void>.delayed(const Duration(milliseconds: 150));
    final items = _read().where((e) => e.id != id).toList();
    await _write(items);
    debugPrint('✅ [LOCAL] delete: $id (sisa: ${items.length})');
  }

  /// Data pilihan form untuk mode lokal (tidak memanggil API).
  @override
  Future<TransactionFormOptions> getFormOptions() async {
    return const TransactionFormOptions(
      wallets: [
        FormOption(id: 'wallet-budget', name: 'Budget Bulanan'),
        FormOption(id: 'wallet-tabungan', name: 'Tabungan'),
      ],
      savingsGoals: [
        FormOption(id: 'goal-darurat', name: 'Dana Darurat'),
        FormOption(id: 'goal-liburan', name: 'Liburan'),
        FormOption(id: 'goal-pendidikan', name: 'Pendidikan'),
        FormOption(id: 'goal-investasi', name: 'Investasi'),
        FormOption(id: 'goal-lainnya', name: 'Lainnya'),
      ],
      incomeCategories: [
        FormOption(id: 'cat-pemasukan', name: 'Pemasukan'),
      ],
      expenseCategories: [
        FormOption(id: 'cat-pengeluaran', name: 'Pengeluaran'),
      ],
    );
  }

  Future<void> reset() async => prefs.remove(_key);
}