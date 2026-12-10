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
  void onInit() {
    super.onInit();
    load();
    loadYearly();
  }

  Future<void> refreshAll() async {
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
      },
    );

    isLoading.value = false;
  }

  Future<void> loadYearly() async {
    final year = selectedYear.value;
    isYearlyLoading.value = true;
    yearlyError.value = null;

    final result = await _getYearly(year);
    if (year != selectedYear.value) return;

    result.fold(
      (failure) {
        yearlyError.value = failure.message;
        debugPrint('❌ [Dashboard] load yearly gagal: ${failure.message}');
      },
      (data) {
        yearly.value = data;
        debugPrint('✅ [Dashboard] load yearly $year berhasil');
      },
    );
    isYearlyLoading.value = false;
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
}