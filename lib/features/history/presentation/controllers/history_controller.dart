import 'package:flutter/foundation.dart';
import 'package:get/get.dart';

import '../../../../core/usecase/usecase.dart';
import '../../../dashboard/presentation/controllers/dashboard_controller.dart';
import '../../../savings/presentation/controllers/savings_controller.dart';
import '../../../transactions/presentation/controllers/transaction_controller.dart';
import '../../domain/entities/history_transaction.dart';
import '../../domain/usecases/delete_history_usecase.dart';
import '../../domain/usecases/get_history_usecase.dart';

enum HistoryTab { all, income, expense }

class HistoryController extends GetxController {
  HistoryController(this._getAll, this._delete);

  final GetHistoryUseCase _getAll;
  final DeleteHistoryUseCase _delete;

  final items = <HistoryTransaction>[].obs;
  final isLoading = true.obs;
  final errorMessage = RxnString();

  final tab = HistoryTab.all.obs;
  final query = ''.obs;
  final dateFrom = Rxn<DateTime>();
  final dateTo = Rxn<DateTime>();
  final category = RxnString();

  bool get hasActiveFilter =>
      dateFrom.value != null || dateTo.value != null || category.value != null;

  static String normalizeCategory(String? raw) {
    final trimmed = (raw ?? '').trim();
    return trimmed.isEmpty ? 'Lainnya' : trimmed;
  }

  /// Daftar kategori unik dari data, untuk dropdown filter.
  List<String> get categories {
    final set = <String>{
      for (final t in items) normalizeCategory(t.category),
    };
    final list = set.toList()
      ..sort((a, b) {
        final aIsOther = a.toLowerCase() == 'lainnya';
        final bIsOther = b.toLowerCase() == 'lainnya';
        if (aIsOther && !bIsOther) return 1;
        if (!aIsOther && bIsOther) return -1;
        return a.toLowerCase().compareTo(b.toLowerCase());
      });
    return list;
  }

  List<HistoryTransaction> get visible {
    final q = query.value.trim().toLowerCase();
    final from = dateFrom.value;
    final to = dateTo.value;
    final cat = category.value?.trim().toLowerCase();

    DateTime onlyDay(DateTime d) => DateTime(d.year, d.month, d.day);

    final list = items.where((t) {
      if (tab.value == HistoryTab.income && !t.isIncome) return false;
      if (tab.value == HistoryTab.expense && t.isIncome) return false;

      final itemCategory = normalizeCategory(t.category);
      if (cat != null && itemCategory.toLowerCase() != cat) return false;

      final d = onlyDay(t.date);
      if (from != null && d.isBefore(onlyDay(from))) return false;
      if (to != null && d.isAfter(onlyDay(to))) return false;

      if (q.isNotEmpty) {
        final hit = t.title.toLowerCase().contains(q) ||
            itemCategory.toLowerCase().contains(q) ||
            (t.note ?? '').toLowerCase().contains(q);
        if (!hit) return false;
      }
      return true;
    }).toList();

    list.sort((a, b) {
      final byDate = b.date.compareTo(a.date);
      return byDate != 0 ? byDate : b.createdAt.compareTo(a.createdAt);
    });
    return list;
  }

  @override
  void onInit() {
    super.onInit();
    load();
  }

  Future<void> load({bool silent = false}) async {
    if (!silent) isLoading.value = true;
    errorMessage.value = null;

    final result = await _getAll(const NoParams());
    result.fold(
      (failure) {
        errorMessage.value = failure.message;
        debugPrint('❌ [History] load gagal: ${failure.message}');
      },
      (data) {
        items.assignAll(data);
        debugPrint('✅ [History] load: ${data.length} transaksi');
      },
    );

    isLoading.value = false;
  }

  void setTab(HistoryTab value) => tab.value = value;

  void applyFilter({DateTime? from, DateTime? to, String? category}) {
    dateFrom.value = from;
    dateTo.value = to;
    this.category.value = category;
  }

  /// Mengembalikan null kalau berhasil, atau pesan error.
  Future<String?> remove(String id) async {
    final result = await _delete(id);
    String? error;
    result.fold((f) => error = f.message, (_) {});

    if (error != null) {
      debugPrint('❌ [History] hapus gagal: $error');
      await load(silent: true);
      return error;
    }

    await load(silent: true);

    if (Get.isRegistered<TransactionController>()) {
      await Get.find<TransactionController>().loadRecent();
    }
    if (Get.isRegistered<DashboardController>()) {
      await Get.find<DashboardController>().refreshAll();
    }
    if (Get.isRegistered<SavingsController>()) {
      await Get.find<SavingsController>().load(silent: true);
    }
    return null;
  }
}