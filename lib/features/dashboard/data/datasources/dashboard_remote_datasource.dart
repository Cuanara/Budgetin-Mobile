import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../../../../core/config/api_endpoint.dart';
import '../../../../core/network/dio_error_mapper.dart';
import '../../../../core/utils/formatter.dart';
import '../../../transactions/domain/entities/transaction_input.dart';
import '../models/dashboard_model.dart';
import '../models/yearly_expense_model.dart';

abstract class DashboardRemoteDataSource {
  Future<DashboardModel> getSummary();

  Future<YearlyExpenseModel> getYearlyExpense(int year);

  Future<void> saveTransaction(TransactionInput input);
}

class DashboardRemoteDataSourceImpl implements DashboardRemoteDataSource {
  DashboardRemoteDataSourceImpl(this.dio);

  final Dio dio;

  // Base URL Dio sudah berakhiran /api, jadi path tidak perlu menambahkan /api.
  static const _walletsPath = '/wallets';

  @override
  Future<DashboardModel> getSummary() async {
    try {
      final response = await dio.get(ApiEndpoint.dashboard);
      final root = _asMap(response.data, 'Respons dashboard');
      final data = _asMap(root['data'] ?? root, 'Data dashboard');

      final balanceData = _asMapOrEmpty(data['current_balance']);
      final savingsData = _asMapOrEmpty(data['current_savings']);
      final monthlyData = _asMapOrEmpty(data['monthly_expense']);
      final expenseSummary = _asMapOrEmpty(data['expense_summary']);

      final monthlyTotal = _toInt(monthlyData['total']);
      final monthlyPercentage =
          _toDouble(monthlyData['percentage_of_budget']);

      final categories = <CategoryExpenseModel>[];
      final rawCategories = monthlyData['by_category'];

      if (rawCategories is List) {
        for (final rawCategory in rawCategories) {
          if (rawCategory is! Map) continue;

          final category = Map<String, dynamic>.from(rawCategory);
          final name = category['name']?.toString().trim();

          categories.add(
            CategoryExpenseModel(
              name: name == null || name.isEmpty ? 'Lainnya' : name,
              percent: _toDouble(category['percentage']),
            ),
          );
        }
      }

      // Gunakan monthly_expense sebagai fallback jika expense_summary
      // kosong atau belum terisi oleh API.
      final apiSpentAmount = _tryInt(expenseSummary['spent_amount']);
      final spendingAmount =
          apiSpentAmount == null ||
                  (apiSpentAmount == 0 && monthlyTotal > 0)
              ? monthlyTotal
              : apiSpentAmount;

      final apiSpendingPercentage =
          _tryDouble(expenseSummary['percentage_used']);
      final spendingPercentage =
          apiSpendingPercentage == null ||
                  (apiSpendingPercentage == 0 && monthlyPercentage > 0)
              ? monthlyPercentage
              : apiSpendingPercentage;

      var budgetAmount = _toInt(expenseSummary['budget_amount']);

      // Jika API belum memberi budget_amount, hitung dari total dan persentase.
      if (budgetAmount == 0 &&
          spendingAmount > 0 &&
          spendingPercentage > 0) {
        budgetAmount =
            (spendingAmount * 100 / spendingPercentage).round();
      }

      final totalTabungan =
          await _trySum(
        ApiEndpoint.savingsGoals,
        ['target_amount', 'target'],
      );
      final totalWishlist = await _trySum(
        ApiEndpoint.wishlists,
        ['price', 'target_price', 'target_amount'],
      );

      var savingsNote = 'Informasi target tabungan belum tersedia.';

      if (totalTabungan != null && totalWishlist != null) {
        final sisa = totalTabungan +
            totalWishlist -
            _toInt(savingsData['amount']);

        savingsNote = sisa > 0
            ? 'Anda masih harus menabung '
                '${Formatter.rupiah(sisa, dot: true)} '
                'lagi untuk memenuhi target tabungan anda'
            : 'Target tabungan anda sudah terpenuhi.';
      }

      // Jumlahkan saldo wallet dari GET /wallets.
      // Kalau request wallet gagal atau formatnya tidak dikenali,
      // gunakan current_balance dari endpoint Dashboard.
      final walletTotal = await _tryGetWalletsTotal();

      return DashboardModel(
        userName: data['user_name']?.toString() ?? '',
        balance: _toInt(balanceData['amount']) + _toInt(savingsData['amount']),
        balanceBadge:
            balanceData['badge']?.toString() ??
                data['balance_badge']?.toString(),
        balanceNote: walletTotal != null
            ? 'Total saldo semua wallet'
            : balanceData['note']?.toString() ??
                data['balance_note']?.toString() ??
                'Saldo pada dompet utama',
        savings: _toInt(savingsData['amount']),
        savingsNote: savingsNote,
        monthlyExpense: monthlyTotal,
        budgetUsedPercent: monthlyPercentage,
        categoryExpenses: categories,
        spendingPercent:
            spendingPercentage.clamp(0.0, 100.0).toDouble(),
        spendingAmount: spendingAmount,
        spendingCaption: budgetAmount > 0
            ? 'Terpakai dari '
                '${Formatter.rupiah(budgetAmount, dot: true)}'
            : 'Total pengeluaran bulan ini',
      );
    } on DioException catch (e) {
      throw mapDioException(e);
    }
  }

  @override
  Future<YearlyExpenseModel> getYearlyExpense(int year) async {
    try {
      final response = await dio.get(
        ApiEndpoint.annualExpenses,
        queryParameters: {'year': year},
      );
      debugPrint('📊 annual: ${jsonEncode(response.data)}', wrapWidth: 800);

      final root = _asMap(response.data, 'Respons pengeluaran tahunan');
      final data = _decode(root['data'] ?? root);
      final rows = _extractYearRows(data, year);

      if (rows.isEmpty) {
        throw const FormatException(
          'API pengeluaran tahunan belum mengirim data bulanan.',
        );
      }

      final metadata = data is Map
          ? Map<String, dynamic>.from(data)
          : <String, dynamic>{};

      final monthByNumber = <int, MonthlyExpenseModel>{};

      for (var index = 0; index < rows.length; index++) {
        final rawRow = rows[index];

        if (rawRow is num || rawRow is String) {
          final month = index + 1;
          if (month <= 12) {
            final total = _toInt(rawRow);
            monthByNumber[month] = MonthlyExpenseModel(
              month: month,
              percent: 0,
              total: total,
              categories: const [],
            );
          }
          continue;
        }

        if (rawRow is! Map) continue;

        final row = Map<String, dynamic>.from(rawRow);
        final monthValue = _tryInt(row['month'] ?? row['month_number']);
        final month =
            monthValue != null && monthValue >= 1 && monthValue <= 12
                ? monthValue
                : index + 1;

        if (month > 12) continue;

        final total = _toInt(
          row['total'] ??
              row['total_expense'] ??
              row['expense_amount'] ??
              row['amount'],
        );

        final rawCategories = row['categories'] ?? row['by_category'];
        final categories = _readMonthCategories(rawCategories);

        monthByNumber[month] = MonthlyExpenseModel(
          month: month,
          percent: _toDouble(
            row['percentage'] ??
                row['percent'] ??
                row['percentage_of_budget'],
          ),
          total: total,
          categories: categories,
        );
      }

      final months = List<MonthlyExpenseModel>.generate(
        12,
        (index) =>
            monthByNumber[index + 1] ??
            MonthlyExpenseModel(
              month: index + 1,
              percent: 0,
              total: 0,
              categories: const [],
            ),
      );

      final calculatedTotal = months.fold<int>(
        0,
        (sum, month) => sum + month.total,
      );

      final totalFromApi = _tryInt(
        metadata['total'] ??
            metadata['total_expense'] ??
            metadata['year_total'],
      );

      return YearlyExpenseModel(
        year: _tryInt(metadata['year']) ?? year,
        total: totalFromApi ?? calculatedTotal,
        budgetUsedPercent: _toDouble(
          metadata['budget_used_percent'] ??
              metadata['percentage_of_budget'] ??
              metadata['percentage_used'],
        ),
        months: months,
      );
    } on DioException catch (e) {
      throw mapDioException(e);
    }
  }

  @override
  Future<void> saveTransaction(TransactionInput input) async {
    try {
      final savingPlanId = input.savingsGoalId?.trim();
      final note = input.note?.trim();

      await dio.post(
        ApiEndpoint.transactions,
        data: {
          'category_id': input.categoryId,
          'wallet_id': input.walletId,
          if (savingPlanId != null && savingPlanId.isNotEmpty)
            'savings_goal_id': savingPlanId,
          'type':
              input.kind == TransactionKind.income ? 'income' : 'expense',
          'amount': input.amount,
          'transaction_date': Formatter.ymd(input.date),
          'description': input.title.trim(),
          if (note != null && note.isNotEmpty) 'notes': note,
        },
      );
    } on DioException catch (e) {
      throw mapDioException(e);
    }
  }

  List<dynamic> _extractYearRows(dynamic data, int year) {
    final decoded = _decode(data);

    if (decoded is List) return decoded;

    if (decoded is Map) {
      final map = Map<String, dynamic>.from(decoded);

      for (final key in const [
        'months',
        'monthly_expenses',
        'monthly_data',
        'by_month',
        'expenses',
      ]) {
        final value = map[key];

        if (value is List) return value;

        if (value is Map && value.isNotEmpty) {
          return _extractYearRows(value, year);
        }
      }

      final yearRows = map[year.toString()];
      if (yearRows is List) return yearRows;

      // Mendukung format object dengan nomor bulan sebagai key:
      // {"1": 100000, "2": 200000, ...}
      final monthEntries = map.entries.where((entry) {
        final month = int.tryParse(entry.key);
        return month != null && month >= 1 && month <= 12;
      }).toList()
        ..sort(
          (a, b) => int.parse(a.key).compareTo(int.parse(b.key)),
        );

      if (monthEntries.isNotEmpty) {
        return monthEntries
            .map(
              (entry) => <String, dynamic>{
                'month': int.parse(entry.key),
                'total': entry.value,
              },
            )
            .toList();
      }
    }

    throw const FormatException(
      'Format data pengeluaran tahunan belum dikenali.',
    );
  }

  List<MonthCategoryExpenseModel> _readMonthCategories(dynamic raw) {
    if (raw is! List) return const [];

    final result = <MonthCategoryExpenseModel>[];

    for (final item in raw) {
      if (item is! Map) continue;

      final category = Map<String, dynamic>.from(item);
      final name = (category['name'] ?? category['category_name'])
          ?.toString()
          .trim();

      result.add(
        MonthCategoryExpenseModel(
          name: name == null || name.isEmpty ? 'Lainnya' : name,
          amount: _toInt(category['amount'] ?? category['total']),
        ),
      );
    }

    return result;
  }

  Map<String, dynamic> _asMapOrEmpty(dynamic value) {
    if (value == null) return const <String, dynamic>{};
    return _asMap(value, 'Objek dashboard');
  }

  /// Mengambil dan menjumlahkan saldo wallet dari GET /wallets.
  ///
  /// Mengembalikan null jika request gagal, respons tidak dikenali,
  /// atau saldo tidak tersedia. Nilai null membuat getSummary()
  /// menggunakan current_balance dari endpoint Dashboard.
  Future<int?> _tryGetWalletsTotal() async {
    try {
      final response = await dio.get<dynamic>(_walletsPath);

      // SEMENTARA: hapus setelah selesai mengecek.
      if (kDebugMode) {
        debugPrint('👛 wallets: ${jsonEncode(response.data)}', wrapWidth: 800);
      }

      dynamic value = _decode(response.data);

      // Mendukung {"data": [...]}.
      if (value is Map) {
        value = _decode(value['data']);
      }

      // Mendukung pagination Laravel:
      // {"data": {"data": [...]}}.
      if (value is Map) {
        value = _decode(value['data']);
      }

      if (value is! List || value.isEmpty) {
        return null;
      }

      var total = 0;
      var foundBalance = false;

      for (final item in value) {
        if (item is! Map) continue;

        final walletBalance = _tryInt(item['balance']);
        if (walletBalance == null) continue;

        total += walletBalance;
        foundBalance = true;
      }

      return foundBalance ? total : null;
    } on DioException {
      return null;
    } on FormatException {
      return null;
    }
  }

  /// Menjumlahkan field pertama yang cocok dari semua item.
  /// Null jika gagal dibaca; penyebabnya dicetak di debug console.
  Future<int?> _trySum(String path, List<String> fields) async {
    try {
      final response = await dio.get<dynamic>(path);
      dynamic value = _decode(response.data);

      // Cari list di dalam objek, maksimal dua tingkat.
      for (var i = 0; i < 2 && value is Map; i++) {
        value = _decode(
          value['data'] ??
              value['items'] ??
              value['wishlists'] ??
              value['savings_goals'],
        );
      }

      if (value is! List) {
        debugPrint('[$path] list data tidak ditemukan');
        return null;
      }

      var total = 0;
      for (final item in value) {
        if (item is! Map) continue;
        // Wishlist yang diarsipkan tidak ikut dihitung.
        if (item['archived_at'] != null) continue;

        int? amount;
        for (final field in fields) {
          amount ??= _tryInt(item[field]);
        }

        if (amount == null) {
          debugPrint('[$path] field $fields tidak ada: ${item.keys.toList()}');
          return null;
        }
        total += amount;
      }

      return total;
    } on DioException catch (e) {
      debugPrint('[$path] gagal: ${e.response?.statusCode} ${e.message}');
      return null;
    } on FormatException catch (e) {
      debugPrint('[$path] format salah: ${e.message}');
      return null;
    }
  }

  Map<String, dynamic> _asMap(dynamic value, String label) {
    final decoded = _decode(value);

    if (decoded is Map<String, dynamic>) return decoded;
    if (decoded is Map) return Map<String, dynamic>.from(decoded);

    throw FormatException('$label bukan objek JSON.');
  }

  dynamic _decode(dynamic value) {
    var result = value;

    // Menangani respons JSON biasa maupun JSON yang ter-encode dua kali.
    for (var i = 0; i < 2 && result is String; i++) {
      final text = result.trim();

      if (text.isEmpty) {
        throw const FormatException('Respons API kosong.');
      }

      try {
        result = jsonDecode(text);
      } on FormatException {
        throw const FormatException('Respons API bukan JSON valid.');
      }
    }

    return result;
  }

  int _toInt(dynamic value) => _tryInt(value) ?? 0;

  int? _tryInt(dynamic value) {
    if (value is num) return value.toInt();
    return num.tryParse(value?.toString() ?? '')?.toInt();
  }

  double _toDouble(dynamic value) => _tryDouble(value) ?? 0;

  double? _tryDouble(dynamic value) {
    if (value is num) return value.toDouble();
    return double.tryParse(value?.toString() ?? '');
  }
}