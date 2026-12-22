import 'package:dartz/dartz.dart' show Either, Unit;
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';

import '../../../../core/errors/failure.dart';
import '../../../../core/usecase/usecase.dart';
import '../../../dashboard/presentation/controllers/dashboard_controller.dart';
import '../../domain/entities/savings_target.dart';
import '../../domain/usecases/add_savings_target_usecase.dart';
import '../../domain/usecases/add_wishlist_to_savings_usecase.dart';
import '../../domain/usecases/get_savings_usecase.dart';

/// Chip filter di halaman "Tabungan".
enum SavingsFilter { all, active, achieved }

/// Pilihan urutan (tombol urut).
enum SavingsSort { original, progressHigh, progressLow, nameAz, targetHigh }

class SavingsController extends GetxController {
  SavingsController(this._get, this._addTarget, this._addWishlist);

  final GetSavingsUseCase _get;
  final AddSavingsTargetUseCase _addTarget;
  final AddWishlistToSavingsUseCase _addWishlist;

  final balance = 0.obs;
  final targets = <SavingsTarget>[].obs;
  final isLoading = true.obs;
  final errorMessage = RxnString();
  final showAll = false.obs;

  // --- Halaman "Tabungan" (pencarian, filter, urutan) ---
  final query = ''.obs;
  final filter = SavingsFilter.all.obs;
  final sort = SavingsSort.original.obs;

  List<SavingsTarget> get goals =>
      targets.where((t) => !t.isWishlist).toList();

  List<SavingsTarget> get wishlist =>
      targets.where((t) => t.isWishlist).toList();

  int get totalSaved => goals.fold<int>(0, (s, t) => s + t.saved);

  /// Total nominal target yang harus dicapai dari target tabungan saja.
  int get totalTarget =>
      goals.fold<int>(0, (s, t) => s + (t.target ?? 0));

  /// Jumlah target tabungan (tidak termasuk item wishlist).
  int get activeCount => goals.length;

  bool get wishlistAchieved =>
      wishlist.isNotEmpty && wishlist.every((t) => t.isFunded);

  int get achievedCount => goals.where((t) => t.isFunded).length;

  /// Jumlah target tabungan yang belum tercapai (angka di chip "Aktif").
  int get notAchievedCount {
    final n = activeCount - achievedCount;
    return n < 0 ? 0 : n;
  }

  /// Total terkumpul dibanding total target dari target tabungan saja.
  double get overallProgress {
    final withTarget = goals.where((t) => t.hasTarget);
    final total = withTarget.fold<int>(0, (s, t) => s + t.target!);
    if (total <= 0) return 0;
    final saved = withTarget.fold<int>(0, (s, t) => s + t.saved);
    return (saved / total).clamp(0.0, 1.0).toDouble();
  }

  SavingsTarget? byId(String id) {
    for (final t in targets) {
      if (t.id == id) return t;
    }
    return null;
  }

  // ---------------------------------------------------------------------
  // Pencarian
  // ---------------------------------------------------------------------

  bool get isSearching => query.value.trim().isNotEmpty;

  void setQuery(String value) => query.value = value.trim();

  void clearQuery() => query.value = '';

  /// Target biasa dan item wishlist yang namanya mengandung semua kata kunci.
  List<SavingsTarget> get searchResults {
    final q = query.value.trim().toLowerCase();
    if (q.isEmpty) return const [];

    final words = q.split(RegExp(r'\s+'));
    return targets.where((t) {
      final name = t.name.toLowerCase();
      return words.every(name.contains);
    }).toList();
  }

  // ---------------------------------------------------------------------
  // Filter dan urutan
  // ---------------------------------------------------------------------

  void setFilter(SavingsFilter value) => filter.value = value;

  void setSort(SavingsSort value) => sort.value = value;

  /// Target biasa setelah difilter dan diurutkan.
  List<SavingsTarget> get filteredGoals {
    final list = goals.where((t) {
      switch (filter.value) {
        case SavingsFilter.all:
          return true;
        case SavingsFilter.active:
          return !t.isFunded;
        case SavingsFilter.achieved:
          return t.isFunded;
      }
    }).toList();

    switch (sort.value) {
      case SavingsSort.original:
        break;
      case SavingsSort.progressHigh:
        list.sort((a, b) => b.progress.compareTo(a.progress));
      case SavingsSort.progressLow:
        list.sort((a, b) => a.progress.compareTo(b.progress));
      case SavingsSort.nameAz:
        list.sort(
          (a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()),
        );
      case SavingsSort.targetHigh:
        list.sort((a, b) => (b.target ?? 0).compareTo(a.target ?? 0));
    }
    return list;
  }

  /// Apakah baris grup "Wishlist" ditampilkan untuk filter saat ini.
  bool get showWishlistGroup {
    if (wishlist.isEmpty) return false;
    switch (filter.value) {
      case SavingsFilter.all:
        return true;
      case SavingsFilter.active:
        return !wishlistAchieved;
      case SavingsFilter.achieved:
        return wishlistAchieved;
    }
  }

  // ---------------------------------------------------------------------
  // Data
  // ---------------------------------------------------------------------

  @override
  void onInit() {
    super.onInit();
    load();
  }

  Future<int?> _resolveDashboardBalance() async {
    if (!Get.isRegistered<DashboardController>()) return null;

    final dashboard = Get.find<DashboardController>();
    final currentBalance = dashboard.summary.value?.balance;
    if (currentBalance != null) {
      return currentBalance;
    }

    await dashboard.load();
    return dashboard.summary.value?.balance;
  }

  Future<void> load({bool silent = false}) async {
    if (!silent) isLoading.value = true;
    errorMessage.value = null;

    final result = await _get(const NoParams());
    await result.fold(
      (failure) async {
        errorMessage.value = failure.message;
        debugPrint('❌ [Savings] load gagal: ${failure.message}');
      },
      (data) async {
        final dashboardBalance = await _resolveDashboardBalance();
        balance.value = dashboardBalance ?? data.balance;
        targets.assignAll(data.targets);
        debugPrint(
          '✅ [Savings] load: ${data.targets.length} target, '
          'balance=${balance.value} (dashboard=$dashboardBalance)',
        );
      },
    );

    isLoading.value = false;
  }

  /// id terisi kalau berhasil, error terisi kalau gagal.
  Future<({String? id, String? error})> addTarget(
    String name,
    int? target,
  ) async {
    final result = await _addTarget(
      AddTargetParams(
        name,
        target,
      ),
    );

    String? id;
    String? error;

    result.fold(
      (failure) => error = failure.message,
      (value) => id = value,
    );

    if (error != null) {
      return (id: null, error: error);
    }

    await load(silent: true);

    return (id: id, error: null);
  }

  /// Dipakai halaman Wishlist saat "Pindahkan Ke Wishlist Tabungan".
  Future<String?> addWishlist({
    required String id,
    required String name,
    required int target,
    required int saved,
    String? link,
  }) =>
      _run(
        () => _addWishlist(
          WishlistToSavingsParams(
            id: id,
            name: name,
            target: target,
            saved: saved,
            link: link,
          ),
        ),
      );

  Future<String?> _run(Future<Either<Failure, Unit>> Function() action) async {
    final result = await action();
    String? error;
    result.fold((failure) => error = failure.message, (_) {});
    if (error != null) {
      debugPrint('❌ [Savings] aksi gagal: $error');
      return error;
    }
    await load(silent: true);
    return null;
  }
}