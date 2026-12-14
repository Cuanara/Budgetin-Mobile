import 'package:flutter/foundation.dart';
import 'package:get/get.dart';

import '../../../../core/usecase/usecase.dart';
import '../../../dashboard/presentation/controllers/dashboard_controller.dart';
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

  /// Dipakai untuk memuat pilihan form (wallet, tabungan, kategori).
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

    isRecentLoading.value = false;
  }

  /// Memuat wallet, tujuan tabungan, dan kategori dari API.
  /// `options` terisi kalau berhasil, selain itu `error` berisi alasannya.
  Future<({TransactionFormOptions? options, String? error})>
      loadFormOptions() async {
    if (isFormLoading.value) {
      return (options: null, error: 'Sedang memuat data form...');
    }

    isFormLoading.value = true;
    final result = await _repository.getFormOptions();
    isFormLoading.value = false;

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
  }

  /// Mengembalikan null kalau berhasil, atau pesan error kalau gagal.
  Future<String?> saveTransaction(TransactionInput input) async {
    if (isSaving.value) return 'Sedang menyimpan...';
    isSaving.value = true;
    debugPrint('⏳ [Transaction] menyimpan: "${input.title}"');

    final result = await _saveTransaction(input);
    String? error;
    result.fold(
      (failure) {
        error = failure.message;
        debugPrint('❌ [Transaction] simpan gagal: ${failure.message}');
      },
      (_) => debugPrint('✅ [Transaction] simpan berhasil'),
    );

    isSaving.value = false;
    if (error != null) return error;

    await loadRecent();

    // Saldo dan grafik di dashboard ikut diperbarui
    if (Get.isRegistered<DashboardController>()) {
      await Get.find<DashboardController>().refreshAll();
    }
    return null;
  }
}