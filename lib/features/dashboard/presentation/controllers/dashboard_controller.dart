import 'package:budgetin_mobile/features/budget/presentation/controllers/budget_controller.dart';
import 'package:budgetin_mobile/features/history/presentation/controllers/history_controller.dart';
import 'package:budgetin_mobile/features/notification/data/services/local_notification_service.dart';
import 'package:budgetin_mobile/features/transactions/presentation/controllers/transaction_controller.dart';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';

import '../../../../core/usecase/usecase.dart';
import '../../domain/entities/dashboard_summary.dart';
import '../../domain/entities/yearly_expense.dart';
import '../../domain/usecases/get_dashboard_summary_usecase.dart';
import '../../domain/usecases/get_yearly_expense_usecase.dart';

class DashboardController extends GetxController {
  DashboardController(this._getSummary, this._getYearly);

  /// Berapa tahun ke depan dan ke belakang (dari tahun sekarang)
  /// yang muncul di pilihan tahun.
  static const int _yearsAhead = 2;
  static const int _yearsBehind = 2;

  final GetDashboardSummaryUseCase _getSummary;
  final GetYearlyExpenseUseCase _getYearly;

  final isLoading = true.obs;
  final errorMessage = RxnString();
  final summary = Rxn<DashboardSummary>();

  final yearly = Rxn<YearlyExpense>();
  final isYearlyLoading = true.obs;
  final yearlyError = RxnString();
  final selectedYear = DateTime.now().year.obs;
  final selectedMonth = RxnInt();

  YearlyExpense? _rawYearly;
  final List<Worker> _workers = [];

  /// Urut dari terbaru: tahun depan dulu, lalu tahun sekarang, lalu mundur.
  final List<int> years = [
    for (
      var y = DateTime.now().year + _yearsAhead;
      y >= DateTime.now().year - _yearsBehind;
      y--
    )
      y,
  ];

  @override
  void onReady() {
    super.onReady();
    LocalNotificationService.instance.flushPendingNavigation();
  }

  @override
  void onInit() {
    super.onInit();
    _bindTransactionSources();
    _initData();
  }

  Future<void> _initData() async {
    await _preloadAuxiliaryControllers();
    await Future.wait([load(), loadYearly()]);
  }

  Future<void> _preloadAuxiliaryControllers() async {
    final futures = <Future<void>>[];

    if (Get.isRegistered<BudgetController>()) {
      futures.add(
        Future<void>(() async {
          try {
            await Get.find<BudgetController>().load(silent: true);
          } catch (_) {}
        }),
      );
    }

    if (Get.isRegistered<HistoryController>()) {
      futures.add(
        Future<void>(() async {
          try {
            await Get.find<HistoryController>().load(silent: true);
          } catch (_) {}
        }),
      );
    }

    if (futures.isNotEmpty) {
      await Future.wait(futures);
    }
  }

  @override
  void onClose() {
    for (final w in _workers) {
      w.dispose();
    }
    _workers.clear();
    super.onClose();
  }

  void _bindTransactionSources() {
    if (Get.isRegistered<HistoryController>()) {
      final history = Get.find<HistoryController>();
      _workers.add(
        ever<List<dynamic>>(history.items, (_) => _reapplyYearlyEnrichment()),
      );
    }

    if (Get.isRegistered<TransactionController>()) {
      final txCtrl = Get.find<TransactionController>();
      _workers.add(
        ever<List<dynamic>>(
          txCtrl.recentTransactions,
          (_) => _reapplyYearlyEnrichment(),
        ),
      );
    }

    if (Get.isRegistered<BudgetController>()) {
      final budget = Get.find<BudgetController>();
      _workers.add(ever<int>(budget.income, (_) => _reapplyYearlyEnrichment()));
      _workers.add(
        ever<List<dynamic>>(
          budget.categories,
          (_) => _reapplyYearlyEnrichment(),
        ),
      );
    }
  }

  void _reapplyYearlyEnrichment() {
    final raw = _rawYearly;
    if (raw == null) return;
    yearly.value = _enrichYearlyCategories(raw);
  }

  Future<void> refreshAll() async {
    await _preloadAuxiliaryControllers();
    await Future.wait([load(), loadYearly()]);
  }

  Future<void> load() async {
    isLoading.value = true;
    errorMessage.value = null;

    final result = await _getSummary(const NoParams());
    result.fold(
      (failure) {
        errorMessage.value = failure.message;
        debugPrint('❌ [Dashboard] load summary gagal: ${failure.message}');
      },
      (data) {
        summary.value = data;
        debugPrint('✅ [Dashboard] load summary berhasil');
        if (_rawYearly != null) {
          yearly.value = _enrichYearlyCategories(_rawYearly!);
        }
      },
    );

    isLoading.value = false;
  }

  Future<void> loadYearly() async {
    final year = selectedYear.value;
    isYearlyLoading.value = true;
    yearlyError.value = null;

    await _preloadAuxiliaryControllers();

    final result = await _getYearly(year);
    if (year != selectedYear.value) return;

    result.fold(
      (failure) {
        yearlyError.value = failure.message;
        debugPrint('❌ [Dashboard] load yearly gagal: ${failure.message}');
      },
      (data) {
        _rawYearly = data;
        yearly.value = _enrichYearlyCategories(data);
        debugPrint('✅ [Dashboard] load yearly $year berhasil');
      },
    );
    isYearlyLoading.value = false;
  }

  double _resolveBudgetUsedPercent(YearlyExpense source) {
    if (source.budgetUsedPercent > 0) {
      return source.budgetUsedPercent;
    }

    if (source.total <= 0) {
      return 0;
    }

    var monthlyBudget = 0;

    if (Get.isRegistered<BudgetController>()) {
      final budget = Get.find<BudgetController>();
      final baseIncome = budget.income.value;
      if (baseIncome > 0) {
        final pct = budget.totalPercent > 0 ? budget.totalPercent : 100;
        monthlyBudget = baseIncome * pct ~/ 100;
      }
    }

    if (monthlyBudget <= 0) {
      final s = summary.value;
      if (s != null && s.spendingAmount > 0 && s.spendingPercent > 0) {
        monthlyBudget = (s.spendingAmount * 100 / s.spendingPercent).round();
      }
    }

    if (monthlyBudget <= 0) return 0;

    final yearlyBudget = monthlyBudget * 12;
    final rawPercent = (source.total / yearlyBudget) * 100;
    if (rawPercent <= 0) return 0;

    final clamped = rawPercent.clamp(0.1, 100.0).toDouble();
    return double.parse(clamped.toStringAsFixed(1));
  }

  YearlyExpense _enrichYearlyCategories(YearlyExpense source) {
    final updatedMonths = <MonthlyExpense>[];

    for (final m in source.months) {
      if (m.categories.isNotEmpty) {
        updatedMonths.add(m);
        continue;
      }

      final totalsByCategory = <String, int>{};

      if (Get.isRegistered<HistoryController>()) {
        final history = Get.find<HistoryController>();
        for (final tx in history.items) {
          if (tx.isIncome) continue;
          if (tx.date.year != source.year || tx.date.month != m.month) {
            continue;
          }

          final rawCat = tx.category.trim();
          final cat = rawCat.isEmpty ? 'Pengeluaran' : rawCat;
          final amt = tx.amount.abs();
          if (amt <= 0) continue;

          totalsByCategory[cat] = (totalsByCategory[cat] ?? 0) + amt;
        }
      }

      if (totalsByCategory.isEmpty &&
          Get.isRegistered<TransactionController>()) {
        final txCtrl = Get.find<TransactionController>();
        for (final tx in txCtrl.recentTransactions) {
          final dynamic item = tx;
          if (_readIsIncome(item)) continue;
          final d = _readDate(item);
          if (d == null || d.year != source.year || d.month != m.month) {
            continue;
          }

          final rawCat = item.category?.toString().trim() ?? '';
          final cat = rawCat.isEmpty ? 'Pengeluaran' : rawCat;
          final amt = _readAmount(item);
          if (amt <= 0) continue;

          totalsByCategory[cat] = (totalsByCategory[cat] ?? 0) + amt;
        }
      }

      var computed = [
        for (final entry in totalsByCategory.entries)
          MonthCategoryExpense(name: entry.key, amount: entry.value),
      ]..sort((a, b) => b.amount.compareTo(a.amount));

      final computedSum = computed.fold<int>(
        0,
        (sum, item) => sum + item.amount,
      );

      if (computed.isEmpty && m.total > 0) {
        final fallbackName = _firstBudgetCategoryName() ?? 'Pengeluaran';
        computed = [MonthCategoryExpense(name: fallbackName, amount: m.total)];
      } else if (m.total > 0 && computedSum > m.total && computedSum > 0) {
        final ratio = m.total / computedSum;
        computed = [
          for (final item in computed)
            MonthCategoryExpense(
              name: item.name,
              amount: (item.amount * ratio).round(),
            ),
        ]..sort((a, b) => b.amount.compareTo(a.amount));
      } else if (m.total > computedSum && computed.isNotEmpty) {
        computed.add(
          MonthCategoryExpense(
            name: 'Pengeluaran lainnya',
            amount: m.total - computedSum,
          ),
        );
        computed.sort((a, b) => b.amount.compareTo(a.amount));
      }

      updatedMonths.add(
        MonthlyExpense(
          month: m.month,
          percent: m.percent,
          total: m.total,
          categories: computed,
        ),
      );
    }

    return YearlyExpense(
      year: source.year,
      total: source.total,
      budgetUsedPercent: _resolveBudgetUsedPercent(source),
      months: updatedMonths,
    );
  }

  String? _firstBudgetCategoryName() {
    if (!Get.isRegistered<BudgetController>()) return null;
    final budget = Get.find<BudgetController>();
    for (final c in budget.categories) {
      final name = c.name.trim();
      if (name.isNotEmpty) return name;
    }
    return null;
  }

  bool _readIsIncome(dynamic item) {
    try {
      if (item.isIncome is bool) return item.isIncome as bool;
    } catch (_) {}
    try {
      final kind = item.kind?.toString().toLowerCase() ?? '';
      return kind.contains('income');
    } catch (_) {}
    return false;
  }

  DateTime? _readDate(dynamic item) {
    try {
      final d = item.date ?? item.transactionDate ?? item.createdAt;
      if (d is DateTime) return d;
    } catch (_) {}
    return null;
  }

  int _readAmount(dynamic item) {
    try {
      final v = item.amount;
      if (v is int) return v.abs();
      if (v is num) return v.abs().round();
      if (v is String) return (int.tryParse(v.replaceAll('.', '')) ?? 0).abs();
    } catch (_) {}
    return 0;
  }

  Future<void> selectYear(int year) async {
    if (year == selectedYear.value) return;
    selectedYear.value = year;
    selectedMonth.value = null;
    _rawYearly = null;
    yearly.value = null;
    await loadYearly();
  }

  void toggleMonth(int month) {
    selectedMonth.value = selectedMonth.value == month ? null : month;
  }
}