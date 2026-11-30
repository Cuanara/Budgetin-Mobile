import 'package:get/get.dart';

import '../../../../core/usecase/usecase.dart';
import '../../domain/entities/dashboard_summary.dart';
import '../../domain/entities/recent_transaction.dart';
import '../../domain/entities/transaction_input.dart';
import '../../domain/entities/yearly_expense.dart';
import '../../domain/usecases/get_dashboard_summary_usecase.dart';
import '../../domain/usecases/get_recent_transactions_usecase.dart';
import '../../domain/usecases/get_yearly_expense_usecase.dart';
import '../../domain/usecases/save_transaction_usecase.dart';

class DashboardController extends GetxController {
  DashboardController(
    this._getSummary,
    this._getYearly,
    this._getRecent,
    this._saveTransaction,
  );

  final GetDashboardSummaryUseCase _getSummary;
  final GetYearlyExpenseUseCase _getYearly;
  final GetRecentTransactionsUseCase _getRecent;
  final SaveTransactionUseCase _saveTransaction;

  // Ringkasan beranda (data contoh)
  final isLoading = true.obs;
  final errorMessage = RxnString();
  final summary = Rxn<DashboardSummary>();

  // Pengeluaran tahunan (data contoh)
  final yearly = Rxn<YearlyExpense>();
  final isYearlyLoading = true.obs;
  final yearlyError = RxnString();
  final selectedYear = DateTime.now().year.obs;
  final selectedMonth = RxnInt(); // null = belum ada bulan dipilih
  final List<int> years = [for (var i = 0; i < 3; i++) DateTime.now().year - i];

  // Transaksi terbaru (API asli)
  final recentTransactions = <RecentTransaction>[].obs;
  final isRecentLoading = true.obs;
  final recentError = RxnString();

  final isSaving = false.obs;

  @override
  void onInit() {
    super.onInit();
    load();
    loadYearly();
    loadRecent();
  }

  Future<void> refreshAll() async {
    await Future.wait([load(), loadYearly(), loadRecent()]);
  }

  Future<void> load() async {
    isLoading.value = true;
    errorMessage.value = null;

    final result = await _getSummary(const NoParams());
    result.fold(
      (failure) {
        errorMessage.value = failure.message;
      },
      (data) {
        summary.value = data;
      },
    );

    isLoading.value = false;
  }

  Future<void> loadYearly() async {
    final year = selectedYear.value;
    isYearlyLoading.value = true;
    yearlyError.value = null;

    final result = await _getYearly(year);
    if (year != selectedYear.value) {
      return; // tahun sudah diganti, abaikan hasil lama
    }

    result.fold(
      (failure) {
        yearlyError.value = failure.message;
      },
      (data) {
        yearly.value = data;
      },
    );
    isYearlyLoading.value = false;
  }

  Future<void> loadRecent() async {
    isRecentLoading.value = true;
    recentError.value = null;

    final result = await _getRecent(const NoParams());
    result.fold(
      (failure) {
        recentError.value = failure.message;
      },
      (items) {
        recentTransactions.assignAll(items);
      },
    );

    isRecentLoading.value = false;
  }

  Future<void> selectYear(int year) async {
    if (year == selectedYear.value) return;
    selectedYear.value = year;
    selectedMonth.value = null;
    yearly.value = null;
    await loadYearly();
  }

  void toggleMonth(int month) {
    selectedMonth.value = selectedMonth.value == month ? null : month;
  }

  /// Mengembalikan null kalau berhasil, atau pesan error kalau gagal.
  Future<String?> saveTransaction(TransactionInput input) async {
    if (isSaving.value) return 'Sedang menyimpan...';
    isSaving.value = true;

    final result = await _saveTransaction(input);
    String? error;
    result.fold(
      (failure) {
        error = failure.message;
      },
      (_) {},
    );

    isSaving.value = false;
    if (error != null) return error;

    await refreshAll(); // saldo, list transaksi, dan chart ikut ter-update
    return null;
  }
}