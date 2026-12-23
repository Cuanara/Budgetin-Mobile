import 'package:budgetin_mobile/features/transactions/domain/entities/transaction_input.dart';
import 'package:budgetin_mobile/features/transactions/presentation/widgets/transaction_success_dialog.dart';
import 'package:budgetin_mobile/routes/app_routes.dart';
import 'package:budgetin_mobile/shared/navigation/bottom_nav_router.dart';
import 'package:budgetin_mobile/shared/widgets/app_bottom_nav.dart';
import 'package:budgetin_mobile/shared/widgets/app_toast.dart';
import 'package:budgetin_mobile/shared/widgets/v_gap.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/formatter.dart';
import '../../../budget/presentation/controllers/budget_controller.dart';
import '../../../transactions/presentation/controllers/transaction_controller.dart';
import '../../../transactions/presentation/widgets/recent_transactions_section.dart';
import '../../../transactions/presentation/widgets/transaction_form_dialog.dart';
import '../controllers/dashboard_controller.dart';
import '../widgets/dashboard_card.dart';
import '../widgets/dashboard_header.dart';
import '../widgets/spending_donut.dart';
import '../widgets/stat_card.dart';
import '../widgets/yearly_expense_card.dart';

class DashboardScreen extends GetView<DashboardController> {
  const DashboardScreen({super.key});

  static const double _maxWidth = 480;

  TransactionController get _tx => Get.find<TransactionController>();

  Future<void> _openTransactionForm(BuildContext context) async {
    if (_tx.isFormLoading.value) return;

    if (!Get.isRegistered<BudgetController>()) {
      AppToast.error(
        'Controller Budget belum tersedia. Pastikan sudah terdaftar di binding.',
      );
      return;
    }

    final budgetController = Get.find<BudgetController>();

    try {
      await budgetController.load();
    } catch (_) {
      AppToast.error('Gagal memuat kategori Budget.');
      return;
    }

    final res = await _tx.loadFormOptions();
    final options = res.options;

    if (options == null) {
      AppToast.error(res.error ?? 'Gagal memuat data form transaksi.');
      return;
    }

    final incomeCategoryId = options.incomeCategoryId;
    final expenseCategoryId = options.expenseCategoryId;

    if (options.wallets.isEmpty) {
      AppToast.error('Belum ada wallet. Buat wallet terlebih dahulu.');
      return;
    }

    if (incomeCategoryId == null && expenseCategoryId == null) {
      AppToast.error('Kategori transaksi belum tersedia.');
      return;
    }

    // Gunakan categoryId dari katalog kategori untuk transaksi,
    // bukan id alokasi Budget.
    final budgetExpenseCategories = budgetController.categories
        .where((category) => category.categoryId?.isNotEmpty ?? false)
        .map(
          (category) =>
              FormOption(id: category.categoryId!, name: category.name),
        )
        .toList(growable: false);

    if (!context.mounted) return;

    final result = await showTransactionFormDialog(
      context,
      wallets: options.wallets,
      savingsGoals: options.savingsGoals,
      incomeCategoryId: incomeCategoryId,
      budgetExpenseCategories: budgetExpenseCategories,
      savingsExpenseCategoryId: expenseCategoryId,
    );

    if (result == null) return;

    final error = await _tx.saveTransaction(result);

    if (error != null) {
      if (context.mounted) {
        AppToast.error(error);
      }
      return;
    }

    if (!context.mounted) return;

    // Langsung tampilkan dialog sukses tanpa delay sebelum muncul.
    await showTransactionSuccessDialog(context, transaction: result);

    // Baru refresh data setelah dialog ditutup.
    await _refresh();
  }

  Future<void> _refresh() async {
    final futures = <Future<void>>[controller.refreshAll(), _tx.loadRecent()];

    if (Get.isRegistered<BudgetController>()) {
      futures.add(Get.find<BudgetController>().load());
    }

    await Future.wait(futures);
  }

  /// Sisa hari sampai hari terakhir bulan ini.
  int _daysLeft() {
    final now = DateTime.now();
    final lastDay = DateTime(now.year, now.month + 1, 0).day;

    return lastDay - now.day;
  }

  /// Saldo dibagi sisa hari. Di hari terakhir, seluruh saldo untuk hari itu.
  String _dailySpendingNote(int balance) {
    final days = _daysLeft() > 0 ? _daysLeft() : 1;
    final daily = balance > 0 ? balance ~/ days : 0;

    return 'Dengan perkiraan pengeluaran harian :\n'
        '${Formatter.rupiah(daily, dot: true)}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      bottomNavigationBar: AppBottomNav(
        currentIndex: 0,
        onTap: (i) => goToTab(i, current: 0),
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [AppColors.mint, Colors.white],
            stops: [0, 0.4],
          ),
        ),
        child: SafeArea(
          bottom: false,
          child: Obx(() {
            final s = controller.summary.value;

            if (s == null) {
              if (controller.isLoading.value) {
                return const Center(
                  child: CircularProgressIndicator(color: AppColors.primary),
                );
              }

              return _ErrorView(
                message: controller.errorMessage.value ?? 'Gagal memuat data.',
                onRetry: controller.load,
              );
            }

            return RefreshIndicator(
              color: AppColors.primary,
              onRefresh: _refresh,
              child: Align(
                alignment: Alignment.topCenter,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: _maxWidth),
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                    children: [
                      DashboardHeader(date: Formatter.longDate(DateTime.now())),
                      const VGap(16),
                      Align(
                        alignment: Alignment.centerRight,
                        child: ElevatedButton.icon(
                          onPressed: () => _openTransactionForm(context),
                          icon: const Icon(Icons.add, size: 16),
                          label: const Text(
                            'Tambah transaksi',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            foregroundColor: Colors.white,
                            elevation: 0,
                            shape: const StadiumBorder(),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 18,
                              vertical: 12,
                            ),
                          ),
                        ),
                      ),
                      const VGap(12),
                      StatCard(
                        title: 'Saldo saat ini',
                        amount: Formatter.rupiah(s.balance, dot: true),
                        badge: '-${_daysLeft()} hari',
                        badgeNegative: true,
                        note: _dailySpendingNote(s.balance),
                      ),
                      const VGap(12),
                      StatCard(
                        title: 'Tabungan saat ini',
                        amount: Formatter.rupiah(s.savings, dot: true),
                        note: s.savingsNote,
                      ),
                      const VGap(12),
                      Obx(
                        () => YearlyExpenseCard(
                          data: controller.yearly.value,
                          isLoading: controller.isYearlyLoading.value,
                          errorMessage: controller.yearlyError.value,
                          years: controller.years,
                          selectedYear: controller.selectedYear.value,
                          selectedMonth: controller.selectedMonth.value,
                          onYearChanged: controller.selectYear,
                          onMonthTap: controller.toggleMonth,
                          onRetry: controller.loadYearly,
                        ),
                      ),
                      const VGap(12),
                      DashboardCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const Text(
                              'Presentase pengeluaran bulanan',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            const VGap(16),
                            Center(
                              child: SpendingDonut(percent: s.spendingPercent),
                            ),
                            const VGap(12),
                            Text(
                              Formatter.rupiah(s.spendingAmount, dot: true),
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w800,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            Text(
                              s.spendingCaption,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 11,
                                color: AppColors.textSecondary,
                              ),
                            ),
                            const VGap(16),
                            const Divider(
                              height: 1,
                              color: AppColors.inputBorder,
                            ),
                            const VGap(16),
                            Obx(
                              () => RecentTransactionsSection(
                                items: _tx.recentTransactions.toList(),
                                isLoading: _tx.isRecentLoading.value,
                                errorMessage: _tx.recentError.value,
                                onRetry: _tx.loadRecent,
                                onSeeAll: () => Get.toNamed(AppRoutes.history),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }),
        ),
      ),
    );
  }
}

class _ErrorView extends StatelessWidget {
  const _ErrorView({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.textSecondary),
            ),
            const SizedBox(height: 16),
            TextButton(
              onPressed: onRetry,
              style: TextButton.styleFrom(foregroundColor: AppColors.primary),
              child: const Text('Coba lagi'),
            ),
          ],
        ),
      ),
    );
  }
}