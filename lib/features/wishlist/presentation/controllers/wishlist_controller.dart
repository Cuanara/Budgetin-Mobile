import 'package:dartz/dartz.dart' show Either, Unit;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart' show DateTimeRange;
import 'package:get/get.dart';

import '../../../../core/errors/failure.dart';
import '../../../../core/usecase/usecase.dart';
import '../../domain/entities/wishlist.dart';
import '../../domain/entities/wishlist_input.dart';
import '../../domain/usecases/add_wishlist_usecase.dart';
import '../../domain/usecases/archive_wishlist_usecase.dart';
import '../../domain/usecases/confirm_wishlist_purchase_usecase.dart';
import '../../domain/usecases/delete_wishlist_usecase.dart';
import '../../domain/usecases/get_wishlists_usecase.dart';
import '../../domain/usecases/restore_wishlist_usecase.dart';
import '../../domain/usecases/set_wishlist_reminder_usecase.dart';

enum WishlistTab { active, archived }

/// Filter kategori.
enum WishlistFilter { all, goods, nonGoods }

/// Filter tanggal dibuat.
enum WishlistDateFilter { all, today, last7, last30, custom }

enum WishlistSort { smallestBudget, largestBudget, oldest, newest }

class WishlistController extends GetxController {
  WishlistController(
    this._getAll,
    this._add,
    this._confirm,
    this._archive,
    this._delete,
    this._setReminder,
    this._restore,
  );

  final GetWishlistsUseCase _getAll;
  final AddWishlistUseCase _add;
  final ConfirmWishlistPurchaseUseCase _confirm;
  final ArchiveWishlistUseCase _archive;
  final DeleteWishlistUseCase _delete;
  final SetWishlistReminderUseCase _setReminder;
  final RestoreWishlistUseCase _restore;

  /// Saran menabung dihitung untuk jangka waktu ini.
  static const suggestionDays = 30;

  final items = <Wishlist>[].obs;
  final isLoading = true.obs;
  final errorMessage = RxnString();

  final tab = WishlistTab.active.obs;
  final filter = WishlistFilter.all.obs;
  final dateFilter = WishlistDateFilter.all.obs;
  final customRange = Rxn<DateTimeRange>();
  final sort = WishlistSort.newest.obs;
  final query = ''.obs;

  /// BARU: true = daftar hanya menampilkan wishlist yang menunggu keputusan.
  final onlyPending = false.obs;

  // TODO: ambil dari fitur Tabungan saat endpoint tersedia (data contoh).
  final savingsBalance = 50000000.obs;

  List<Wishlist> get _activeItems =>
      items.where((w) => w.status == WishlistStatus.active).toList();

  int get activeCount => _activeItems.length;

  int get archivedCount =>
      items.where((w) => w.status == WishlistStatus.archived).length;

  bool get hasActiveFilter =>
      filter.value != WishlistFilter.all ||
      dateFilter.value != WishlistDateFilter.all;

  Wishlist? byId(String id) {
    for (final w in items) {
      if (w.id == id) return w;
    }
    return null;
  }

  // -------------------------------------------------------------------
  // BARU: wishlist yang masa tundanya habis dan belum dijawab
  // -------------------------------------------------------------------

  bool _isPending(Wishlist w) =>
      w.status == WishlistStatus.active && w.isDelayOver && !w.delayDecided;

  List<Wishlist> get pendingItems => items.where(_isPending).toList();

  int get pendingCount => items.where(_isPending).length;

  /// Mode "hanya yang menunggu keputusan" aktif hanya kalau masih ada yang menunggu.
  bool get focusPending => onlyPending.value && pendingCount > 0;

  void showPendingOnly(bool value) => onlyPending.value = value;

  /// Wishlist aktif pertama yang masa tundanya habis dan belum dijawab.
  Wishlist? get pendingDecision {
    for (final w in items) {
      if (_isPending(w)) return w;
    }
    return null;
  }

  /// Kekurangan dana untuk semua target wishlist aktif, setelah dikurangi saldo.
  int get needMore {
    final total = _activeItems.fold<int>(0, (s, w) => s + w.remainingAmount);
    final diff = total - savingsBalance.value;
    return diff < 0 ? 0 : diff;
  }

  /// Apakah saldo tabungan cukup untuk membeli wishlist ini.
  bool canAfford(Wishlist w) => savingsBalance.value >= w.targetAmount;

  bool _inDateRange(Wishlist w) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final d = DateTime(w.createdAt.year, w.createdAt.month, w.createdAt.day);

    switch (dateFilter.value) {
      case WishlistDateFilter.all:
        return true;
      case WishlistDateFilter.today:
        return d == today;
      case WishlistDateFilter.last7:
        return !d.isBefore(today.subtract(const Duration(days: 6)));
      case WishlistDateFilter.last30:
        return !d.isBefore(today.subtract(const Duration(days: 29)));
      case WishlistDateFilter.custom:
        final r = customRange.value;
        if (r == null) return true;
        final start = DateTime(r.start.year, r.start.month, r.start.day);
        final end = DateTime(r.end.year, r.end.month, r.end.day);
        return !d.isBefore(start) && !d.isAfter(end);
    }
  }

  List<Wishlist> get visible {
    final status = tab.value == WishlistTab.active
        ? WishlistStatus.active
        : WishlistStatus.archived;
    final q = query.value.trim().toLowerCase();
    final f = filter.value;
    final pendingOnly = status == WishlistStatus.active && focusPending;

    final list = items.where((w) {
      if (w.status != status) return false;
      if (pendingOnly && !_isPending(w)) return false;
      if (f == WishlistFilter.goods && w.category != WishlistCategory.goods) {
        return false;
      }
      if (f == WishlistFilter.nonGoods &&
          w.category != WishlistCategory.nonGoods) {
        return false;
      }
      if (!_inDateRange(w)) return false;
      if (q.isNotEmpty && !w.name.toLowerCase().contains(q)) return false;
      return true;
    }).toList();

    switch (sort.value) {
      case WishlistSort.smallestBudget:
        list.sort((a, b) => a.targetAmount.compareTo(b.targetAmount));
      case WishlistSort.largestBudget:
        list.sort((a, b) => b.targetAmount.compareTo(a.targetAmount));
      case WishlistSort.oldest:
        list.sort((a, b) => a.createdAt.compareTo(b.createdAt));
      case WishlistSort.newest:
        list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    }
    return list;
  }

  /// Wishlist yang diarsipkan, terbaru di atas (dipakai tab Arsip).
  List<Wishlist> get archivedItems {
    final list = items.where((w) => w.status == WishlistStatus.archived).toList()
      ..sort((a, b) => b.delayEndsAt.compareTo(a.delayEndsAt));
    return list;
  }

  @override
  void onInit() {
    super.onInit();
    load();
  }

  Future<void> load() async {
    isLoading.value = true;
    errorMessage.value = null;

    final result = await _getAll(const NoParams());
    result.fold(
      (failure) {
        errorMessage.value = failure.message;
        debugPrint('❌ [Wishlist] load gagal: ${failure.message}');
      },
      (data) {
        items.assignAll(data);
        debugPrint('✅ [Wishlist] load: ${data.length} item');
      },
    );

    isLoading.value = false;
  }

  void setTab(WishlistTab value) => tab.value = value;
  void setSort(WishlistSort value) => sort.value = value;

  void applyFilter({
    required WishlistFilter category,
    required WishlistDateFilter date,
    DateTimeRange? range,
  }) {
    filter.value = category;
    dateFilter.value = date;
    customRange.value = date == WishlistDateFilter.custom ? range : null;
  }

  /// Semua aksi mengembalikan null kalau berhasil, atau pesan error.
  Future<String?> add(WishlistInput input) => _run(() => _add(input));

  Future<String?> confirmPurchase(String id) => _run(() => _confirm(id));

  Future<String?> archive(String id) => _run(() => _archive(id));

  Future<String?> restore(String id) => _run(() => _restore(id));

  Future<String?> remove(String id) => _run(() => _delete(id));

  Future<String?> setReminder(String id, bool enabled) =>
      _run(() => _setReminder(SetReminderParams(id, enabled)));

  Future<String?> _run(
    Future<Either<Failure, Unit>> Function() action,
  ) async {
    final result = await action();
    String? error;
    result.fold((failure) => error = failure.message, (_) {});
    if (error != null) {
      debugPrint('❌ [Wishlist] aksi gagal: $error');
      return error;
    }
    await load();
    return null;
  }
}