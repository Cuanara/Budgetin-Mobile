import 'package:flutter/foundation.dart';
import 'package:get/get.dart';

import '../../../savings/presentation/controllers/savings_controller.dart';
import '../../domain/entities/rollover.dart';
import '../../domain/repositories/budget_repository.dart';
import 'budget_controller.dart';

class BudgetRolloverController extends GetxController {
  BudgetRolloverController(this._repository);

  final BudgetRepository _repository;

  final history = <RolloverHistoryItem>[].obs;
  final isHistoryLoading = false.obs;
  final historyError = RxnString();
  final isSubmitting = false.obs;

  /// Cek sisa budget bulan lalu. `check` terisi kalau ada yang bisa
  /// dialokasikan, selain itu `error` berisi alasannya.
  Future<({RolloverCheck? check, String? error})> check() async {
    final result = await _repository.checkRollover();

    return result.fold<({RolloverCheck? check, String? error})>(
      (failure) => (check: null, error: failure.message),
      (data) {
        if (!data.hasRollover) {
          return (
            check: null,
            error: 'Tidak ada sisa budget bulan lalu untuk dialokasikan.',
          );
        }
        return (check: data, error: null);
      },
    );
  }

  /// Mengembalikan null kalau berhasil, atau pesan error.
  Future<String?> submit(RolloverRequest request) async {
    isSubmitting.value = true;
    final result = await _repository.rollover(request);
    isSubmitting.value = false;

    String? error;
    result.fold((failure) => error = failure.message, (_) {});

    if (error != null) {
      debugPrint('❌ [Rollover] gagal: $error');
      return error;
    }

    debugPrint('✅ [Rollover] berhasil -> ${request.label}');

    // Segarkan data yang terpengaruh.
    loadHistory(silent: true);
    if (Get.isRegistered<BudgetController>()) {
      Get.find<BudgetController>().load(silent: true);
    }
    if (request.destination == RolloverDestination.savings &&
        Get.isRegistered<SavingsController>()) {
      Get.find<SavingsController>().load(silent: true);
    }

    return null;
  }

  Future<void> loadHistory({bool silent = false}) async {
    if (!silent) isHistoryLoading.value = true;
    historyError.value = null;

    final result = await _repository.getRolloverHistory();
    result.fold(
      (failure) {
        historyError.value = failure.message;
        debugPrint('❌ [Rollover] riwayat gagal: ${failure.message}');
      },
      (items) {
        history.assignAll(items);
        debugPrint('✅ [Rollover] riwayat: ${items.length} data');
      },
    );

    isHistoryLoading.value = false;
  }
}