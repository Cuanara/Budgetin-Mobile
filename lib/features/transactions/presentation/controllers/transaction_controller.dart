import 'package:flutter/foundation.dart';
import 'package:get/get.dart';

import '../../../../core/usecase/usecase.dart';
import '../../../dashboard/presentation/controllers/dashboard_controller.dart';
import '../../domain/entities/recent_transaction.dart';
import '../../domain/entities/transaction_input.dart';
import '../../domain/usecases/get_recent_transactions_usecase.dart';
import '../../domain/usecases/save_transaction_usecase.dart';

class TransactionController extends GetxController {
  TransactionController(this._getRecent, this._saveTransaction);

  final GetRecentTransactionsUseCase _getRecent;
  final SaveTransactionUseCase _saveTransaction;

  final recentTransactions = <RecentTransaction>[].obs;
  final isRecentLoading = true.obs;
  final recentError = RxnString();
  final isSaving = false.obs;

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