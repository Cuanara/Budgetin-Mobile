import 'package:budgetin_mobile/core/config/api_endpoint.dart';
import 'package:budgetin_mobile/features/budget/domain/entities/category_option.dart';
import 'package:dio/dio.dart';

import '../../domain/entities/add_category_input.dart';
import '../../domain/entities/rollover.dart';
import '../models/budget_model.dart';
import '../models/rollover_model.dart';

abstract class BudgetRemoteDataSource {
  Future<BudgetOverviewModel> getOverview();

  Future<void> updateIncome(int income);

  Future<void> addCategory(AddCategoryInput input);

  Future<void> deleteCategory(String id);

  /// Kategori pengeluaran untuk dropdown tambah kategori.
  Future<List<CategoryOption>> getCategoryOptions();

  // --- Rollover ---

  Future<RolloverCheck> checkRollover();

  Future<void> rollover(RolloverRequest request);

  Future<List<RolloverHistoryItem>> getRolloverHistory();
}

class BudgetRemoteDataSourceImpl implements BudgetRemoteDataSource {
  BudgetRemoteDataSourceImpl(this._dio);

  final Dio _dio;

  static const _walletsPath = '/wallets';
  static const _categoriesPath = '/categories';
  static const _rolloverCheckPath = '/budgets/rollover/check';
  static const _rolloverPath = '/budgets/rollover';
  static const _rolloverHistoryPath = '/budgets/rollover/history';

 @override
Future<BudgetOverviewModel> getOverview() async {
  final response = await _dio.get<dynamic>(ApiEndpoint.budgets);
  final payload = response.data;

  if (payload is! Map) {
    throw const FormatException(
      'Response API budget bukan object JSON.',
    );
  }

  final json = {
    for (final entry in payload.entries)
      entry.key.toString(): entry.value,
  };

  final walletBalance = await _getBudgetWalletBalance();

  return BudgetOverviewModel.fromJson(
    json,
    budgetWalletBalance: walletBalance,
  );
}

  /// Ambil saldo wallet yang namanya "Budget Bulanan".
  ///
  /// Nilai null berarti wallet tidak ditemukan atau request /wallets gagal.
  /// Null tidak diganti dengan total_income agar angka pemasukan tidak
  /// disalahartikan sebagai saldo yang bisa dibelanjakan.
  Future<int?> _getBudgetWalletBalance() async {
  try {
    final response = await _dio.get<dynamic>(_walletsPath);

    dynamic rows = response.data;

    // Bentuk biasa: {"data": [...]}
    if (rows is Map) {
      rows = rows['data'];
    }

    // Bentuk pagination: {"data": {"data": [...]}}
    if (rows is Map) {
      rows = rows['data'];
    }

    if (rows is! List) return null;

    const preferredNames = ['main wallet', 'budget bulanan'];

    for (final targetName in preferredNames) {
      for (final row in rows) {
        if (row is! Map) continue;

        final name = row['name']?.toString().trim().toLowerCase();
        if (name != targetName) continue;

        final balance = row['balance'];

        if (balance is num) return balance.toInt();

        return num.tryParse(balance?.toString() ?? '')?.toInt();
      }
    }

    return null;
  } catch (_) {
    // Kalau saldo wallet gagal dimuat, data budget tetap bisa ditampilkan.
    return null;
  }
}

  /// POST /api/budgets/allocations
  ///
  /// Field source_* hanya dikirim kalau jatah yang belum dialokasikan
  /// tidak cukup dan harus memotong kategori lain.
  @override
  Future<void> addCategory(AddCategoryInput input) async {
    final categoryId = input.categoryId?.trim();
    final sourceCategoryId = input.takeFromId.trim();
    final sourceAllocationId = input.sourceAllocationId?.trim();

    final month = input.month;
    final year = input.year;

    if (month == null || month < 1 || month > 12) {
      throw const FormatException(
        'Periode bulan budget belum tersedia.',
      );
    }

    if (year == null || year <= 0) {
      throw const FormatException(
        'Periode tahun budget belum tersedia.',
      );
    }

    final hasSourceAllocation =
        sourceAllocationId != null && sourceAllocationId.isNotEmpty;

    if (sourceCategoryId.isNotEmpty && !hasSourceAllocation) {
      throw const FormatException(
        'ID kategori sumber dan ID alokasi sumber belum lengkap.',
      );
    }

    await _dio.post<dynamic>(
      ApiEndpoint.budgetAllocations,
      data: {
        'month': month,
        'year': year,
        'name': input.name.trim(),
        'percentage': input.percent,

        if (categoryId != null && categoryId.isNotEmpty)
          'category_id': categoryId,

        if (sourceCategoryId.isNotEmpty)
          'source_category_id': sourceCategoryId,

        if (sourceAllocationId != null &&
            sourceAllocationId.isNotEmpty)
          'source_allocation_id': sourceAllocationId,
      },
    );
  }

  @override
  Future<void> deleteCategory(String id) async {
    await _dio.delete<dynamic>(
      ApiEndpoint.budgetAllocationById(id),
    );
  }

  @override
  Future<void> updateIncome(int income) async {
    throw UnsupportedError(
      'Endpoint untuk mengubah pemasukan belum tersedia di Swagger.',
    );
  }

  /// GET /api/categories, hanya kategori bertipe expense.
  @override
  Future<List<CategoryOption>> getCategoryOptions() async {
    final response = await _dio.get<dynamic>(_categoriesPath);

    dynamic rows = response.data;
    if (rows is Map) rows = rows['data'];

    if (rows is! List) {
      throw const FormatException(
        'Response kategori bukan daftar JSON.',
      );
    }

    return [
      for (final row in rows)
        if (row is Map &&
            row['id'] != null &&
            row['type']?.toString() == 'expense')
          CategoryOption(
            id: row['id'].toString(),
            name: row['name']?.toString() ?? '-',
          ),
    ];
  }

  // ---------------------------------------------------------------------
  // Rollover
  // ---------------------------------------------------------------------

  @override
  Future<RolloverCheck> checkRollover() async {
    final response = await _dio.get<dynamic>(_rolloverCheckPath);
    return parseRolloverCheck(response.data);
  }

  @override
  Future<void> rollover(RolloverRequest request) async {
    final toSavings =
        request.destination == RolloverDestination.savings;

    if (toSavings &&
        (request.savingsGoalId?.trim().isEmpty ?? true)) {
      throw const FormatException(
        'Pilih tabungan tujuan terlebih dahulu.',
      );
    }

    await _dio.post<dynamic>(
      _rolloverPath,
      data: {
        'source_month': request.sourceMonth,
        'source_year': request.sourceYear,
        'target_type':
            toSavings ? 'savings_goal' : 'next_month_budget',
        if (toSavings) 'savings_goal_id': request.savingsGoalId,
      },
    );
  }

  @override
  Future<List<RolloverHistoryItem>> getRolloverHistory() async {
    try {
      final response = await _dio.get<dynamic>(_rolloverHistoryPath);
      return parseRolloverHistory(response.data);
    } on DioException catch (e) {
      // Backend kadang membalas 404 saat belum ada riwayat.
      if (e.response?.statusCode == 404) return const [];
      rethrow;
    }
  }
}