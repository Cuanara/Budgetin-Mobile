import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/formatter.dart';
import '../../../../shared/widgets/app_bottom_nav.dart';
import '../../../../shared/widgets/primary_button.dart';
import '../../../../shared/widgets/v_gap.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../domain/entities/transaction_input.dart';
import '../controllers/dashboard_controller.dart';
import '../widgets/dashboard_card.dart';
import '../widgets/dashboard_header.dart';
import '../widgets/recent_transactions_section.dart';
import '../widgets/spending_donut.dart';
import '../widgets/stat_card.dart';
import '../widgets/transaction_form_dialog.dart';
import '../widgets/yearly_expense_card.dart';

class DashboardScreen extends GetView<DashboardController> {
  const DashboardScreen({super.key});

  static const double _maxWidth = 480;

  Future<void> _openTransactionForm(BuildContext context) async {
    final result = await showTransactionFormDialog(
      context,
      // TODO: WAJIB diganti dengan UUID asli dari database/API.
      // Backend menolak id palsu (422), cara mengambilnya ada di penjelasan.
      wallets: const [
        FormOption(id: 'wallet-budget', name: 'Budget Bulanan'),
        FormOption(id: 'wallet-tabungan', name: 'Tabungan'),
      ],
      savingsGoals: const [
        FormOption(id: 'goal-darurat', name: 'Dana Darurat'),
        FormOption(id: 'goal-liburan', name: 'Liburan'),
        FormOption(id: 'goal-pendidikan', name: 'Pendidikan'),
        FormOption(id: 'goal-investasi', name: 'Investasi'),
        FormOption(id: 'goal-lainnya', name: 'Lainnya'),
      ],
      incomeCategoryId: 'cat-pemasukan',
      budgetExpenseCategoryId: 'cat-pengeluaran',
      savingsExpenseCategoryId: 'cat-tabungan',
    );
    if (result == null) return; // ditutup tanpa simpan

    final error = await controller.saveTransaction(result);
    if (error != null) {
      Get.snackbar(
        'Gagal menyimpan',
        error,
        snackPosition: SnackPosition.BOTTOM,
        margin: const EdgeInsets.all(16),
      );
    } else {
      Get.snackbar(
        'Berhasil',
        'Transaksi tersimpan.',
        snackPosition: SnackPosition.BOTTOM,
        margin: const EdgeInsets.all(16),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      bottomNavigationBar: AppBottomNav(
        currentIndex: 0,
        onTap: (_) {
          // TODO: pindah tab (Wishlist, Budget, Tabungan, Riwayat) setelah halamannya ada
        },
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
              onRefresh: controller.refreshAll,
              child: Align(
                alignment: Alignment.topCenter,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: _maxWidth),
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                    children: [
                      DashboardHeader(
                        date: Formatter.longDate(DateTime.now()),
                        userName: s.userName,
                        onLogout: () => Get.find<AuthController>().logout(),
                      ),
                      const VGap(16),
                      LayoutBuilder(
                        builder: (context, constraints) {
                          // Setengah lebar, tapi minimal 170 supaya teks tidak terpotong di HP kecil
                          final width = math.min(
                            constraints.maxWidth,
                            math.max(170.0, constraints.maxWidth * 0.5),
                          );

                          return Align(
                            alignment: Alignment.centerRight,
                            child: SizedBox(
                              width: width,
                              child: PrimaryButton(
                                label: '+ Tambah transaksi',
                                onPressed: () => _openTransactionForm(context),
                              ),
                            ),
                          );
                        },
                      ),
                      const VGap(12),
                      StatCard(
                        title: 'Saldo saat ini',
                        amount: Formatter.rupiah(s.balance, dot: true),
                        badge: s.balanceBadge,
                        badgeNegative: true,
                        note: s.balanceNote,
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
                                items: controller.recentTransactions.toList(),
                                isLoading: controller.isRecentLoading.value,
                                errorMessage: controller.recentError.value,
                                onRetry: controller.loadRecent,
                                onSeeAll: () {
                                  // TODO: buka halaman riwayat
                                },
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