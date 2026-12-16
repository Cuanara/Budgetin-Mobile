import 'package:budgetin_mobile/features/budget/presentation/controllers/budget_controller.dart';
import 'package:budgetin_mobile/features/wishlist/presentation/controllers/wishlist_controller.dart';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';

import '../../../../core/usecase/usecase.dart';
import '../../../dashboard/presentation/controllers/dashboard_controller.dart';
import '../../../savings/presentation/controllers/savings_controller.dart';
import '../../domain/entities/recent_transaction.dart';
import '../../domain/entities/transaction_form_options.dart';
import '../../domain/entities/transaction_input.dart';
import '../../domain/repositories/transaction_repository.dart';
import '../../domain/usecases/get_recent_transactions_usecase.dart';
import '../../domain/usecases/save_transaction_usecase.dart';

class TransactionController extends GetxController {
  TransactionController(this._getRecent, this._saveTransaction);

  final GetRecentTransactionsUseCase _getRecent;
  final SaveTransactionUseCase _saveTransaction;

  TransactionRepository get _repository => Get.find<TransactionRepository>();

  final recentTransactions = <RecentTransaction>[].obs;
  final isRecentLoading = true.obs;
  final recentError = RxnString();
  final isSaving = false.obs;
  final isFormLoading = false.obs;

  @override
  void onInit() {
    super.onInit();
    loadRecent();
  }

  Future<void> loadRecent() async {
    isRecentLoading.value = true;
    recentError.value = null;

    final result = await _getRecent(const NoParams());

    result.fold(
      (failure) {
        recentError.value = failure.message;
        debugPrint('❌ [Transaction] load recent gagal: ${failure.message}');
      },
      (items) {
        recentTransactions.assignAll(items);
        debugPrint('✅ [Transaction] load recent: ${items.length} transaksi');
      },
    );

    if (Get.isRegistered<BudgetController>()) {
      await Get.find<BudgetController>().load(silent: true);
    }

    isRecentLoading.value = false;
  }

  Future<({TransactionFormOptions? options, String? error})>
  loadFormOptions() async {
    if (isFormLoading.value) {
      return (options: null, error: 'Sedang memuat data form...');
    }

    isFormLoading.value = true;

    try {
      final result = await _repository.getFormOptions();

      return result.fold<({TransactionFormOptions? options, String? error})>(
        (failure) {
          debugPrint('❌ [Transaction] load form gagal: ${failure.message}');
          return (options: null, error: failure.message);
        },
        (data) {
          debugPrint(
            '✅ [Transaction] form: ${data.wallets.length} wallet, '
            '${data.savingsGoals.length} tabungan, '
            '${data.incomeCategories.length} kategori masuk, '
            '${data.expenseCategories.length} kategori keluar',
          );
          return (options: data, error: null);
        },
      );
    } finally {
      isFormLoading.value = false;
    }
  }

  Future<void> _refreshSafely(
    String label,
    Future<void> Function() action,
  ) async {
    try {
      await action();
    } catch (error) {
      debugPrint('⚠️ [Transaction] refresh $label gagal: $error');
    }
  }

  /// Null berarti transaksi berhasil disimpan.
  Future<String?> saveTransaction(TransactionInput input) async {
    if (isSaving.value) return 'Sedang menyimpan...';

    isSaving.value = true;
    debugPrint('⏳ [Transaction] menyimpan: "${input.title}"');

    try {
      final result = await _saveTransaction(input);

      String? error;

      result.fold(
        (failure) {
          error = failure.message;
          debugPrint('❌ [Transaction] simpan gagal: ${failure.message}');
        },
        (_) {
          debugPrint('✅ [Transaction] simpan berhasil');
        },
      );

      if (error != null) return error;

      // Muat ulang transaksi terbaru.
      await _refreshSafely('transaksi terbaru', loadRecent);

      // Pemasukan, pengeluaran, dan saldo Dashboard ikut diperbarui.
      if (Get.isRegistered<DashboardController>()) {
        await _refreshSafely(
          'Dashboard',
          () => Get.find<DashboardController>().refreshAll(),
        );
      }

      if (Get.isRegistered<SavingsController>()) {
        await Get.find<SavingsController>().load(silent: true);
      }

      // Budget dihitung ulang dari data GET /budgets dan GET /wallets.
      if (Get.isRegistered<BudgetController>()) {
        await _refreshSafely(
          'Budget',
          () => Get.find<BudgetController>().load(silent: true),
        );
      }

      // Muat ulang target tabungan jika transaksi memilih target.
      final targetId = input.savingsGoalId?.trim();

      if (targetId != null && targetId.isNotEmpty) {
        if (Get.isRegistered<SavingsController>()) {
          await _refreshSafely(
            'Tabungan',
            () => Get.find<SavingsController>().load(silent: true),
          );
        }

        if (Get.isRegistered<WishlistController>()) {
          await _refreshSafely(
            'Wishlist',
            () => Get.find<WishlistController>().load(),
          );
        }
      }

      return null;
    } catch (error) {
      debugPrint('❌ [Transaction] gagal menyimpan transaksi: $error');
      return error.toString();
    } finally {
      isSaving.value = false;
    }
  }
}
