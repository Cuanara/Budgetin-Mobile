import 'package:dartz/dartz.dart' show Either, Unit;
import 'package:flutter/foundation.dart';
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

enum WishlistTab {
  active,
  archived,
}

enum WishlistQuickFilter {
  delayPending,
  delayFinished,
  achieved,
  notAchieved,
}

enum WishlistSort {
  smallestBudget,
  largestBudget,
  oldest,
  newest,
}

class WishlistController extends GetxController {
  WishlistController(
    this._getAll,
    this._getById,
    this._add,
    this._confirm,
    this._archive,
    this._delete,
    this._setReminder,
    this._restore,
  );

  final GetWishlistsUseCase _getAll;
  final GetWishlistByIdUseCase _getById;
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

  final isDetailLoading = false.obs;
  final detailErrorMessage = RxnString();

  final tab = WishlistTab.active.obs;
  final quickFilter = Rxn<WishlistQuickFilter>();
  final sort = WishlistSort.newest.obs;
  final query = ''.obs;

  /// Wishlist yang sudah berhasil ditambahkan ke Tabungan pada sesi ini.
  /// Penanda ini masih berlaku selama sesi aplikasi.
  final addedToSavingsIds = <String>{}.obs;

  /// Mode hanya menampilkan Wishlist yang menunggu keputusan.
  final onlyPending = false.obs;

  /// Belum dipetakan ke saldo aktual dari API/fitur Tabungan.
  /// Nilai 0 dipakai agar saldo contoh tidak menyebabkan status "cukup"
  /// sebelum sumber saldo yang benar dihubungkan.
  final savingsBalance = 0.obs;

  List<Wishlist> get _activeItems {
    return items
        .where((wishlist) => wishlist.status == WishlistStatus.active)
        .toList();
  }

  int get activeCount => _activeItems.length;

  int get archivedCount {
    return items
        .where((wishlist) => wishlist.status == WishlistStatus.archived)
        .length;
  }

  bool get hasActiveFilter => quickFilter.value != null;

  bool hasBeenAddedToSavings(String id) {
    return addedToSavingsIds.contains(id);
  }

  void markAddedToSavings(String id) {
    addedToSavingsIds.add(id);
  }

  Wishlist? byId(String id) {
    for (final wishlist in items) {
      if (wishlist.id == id) return wishlist;
    }
    return null;
  }

  /// Fetch detail dari API, lalu sinkronkan hasilnya ke cache items.
  Future<Wishlist?> loadDetail(String id) async {
    isDetailLoading.value = true;
    detailErrorMessage.value = null;

    try {
      final result = await _getById(id);
      Wishlist? detail;

      result.fold(
        (failure) {
          detailErrorMessage.value = failure.message;
          debugPrint(
            '❌ [Wishlist] detail gagal: ${failure.message}',
          );
        },
        (wishlist) {
          detail = wishlist;
          _upsertWishlist(wishlist);
          debugPrint('✅ [Wishlist] detail berhasil: ${wishlist.id}');
        },
      );

      return detail;
    } finally {
      isDetailLoading.value = false;
    }
  }

  void _upsertWishlist(Wishlist wishlist) {
    final index = items.indexWhere((item) => item.id == wishlist.id);

    if (index == -1) {
      items.add(wishlist);
    } else {
      items[index] = wishlist;
    }
  }

  // ---------------------------------------------------------------------------
  // Wishlist yang masa tundanya habis dan belum dijawab
  // ---------------------------------------------------------------------------

  bool _isPending(Wishlist wishlist) {
    return wishlist.status == WishlistStatus.active &&
        wishlist.isDelayOver &&
        !wishlist.delayDecided;
  }

  List<Wishlist> get pendingItems {
    return items.where(_isPending).toList();
  }

  int get pendingCount {
    return items.where(_isPending).length;
  }

  /// Mode "hanya yang menunggu keputusan" aktif selama masih ada yang menunggu.
  bool get focusPending {
    return onlyPending.value && pendingCount > 0;
  }

  void showPendingOnly(bool value) {
    onlyPending.value = value;
  }

  Wishlist? get pendingDecision {
    for (final wishlist in items) {
      if (_isPending(wishlist)) return wishlist;
    }
    return null;
  }

  /// Kekurangan dana untuk semua target Wishlist aktif setelah dikurangi saldo.
  int get needMore {
    final total = _activeItems.fold<int>(
      0,
      (sum, wishlist) => sum + wishlist.remainingAmount,
    );

    final difference = total - savingsBalance.value;
    return difference < 0 ? 0 : difference;
  }

  bool canAfford(Wishlist wishlist) {
    return savingsBalance.value >= wishlist.targetAmount;
  }

  bool _matchesQuickFilter(Wishlist wishlist) {
    switch (quickFilter.value) {
      case WishlistQuickFilter.delayPending:
        return !wishlist.isDelayOver;

      case WishlistQuickFilter.delayFinished:
        return wishlist.isDelayOver;

      case WishlistQuickFilter.achieved:
        return wishlist.isFunded;

      case WishlistQuickFilter.notAchieved:
        return !wishlist.isFunded;

      case null:
        return true;
    }
  }

  /// Wishlist berdasarkan tab, filter, pencarian, dan urutan.
  List<Wishlist> get visible {
    final status = tab.value == WishlistTab.active
        ? WishlistStatus.active
        : WishlistStatus.archived;

    final searchQuery = query.value.trim().toLowerCase();
    final pendingOnly =
        status == WishlistStatus.active && focusPending;

    final list = items.where((wishlist) {
      if (wishlist.status != status) return false;
      if (pendingOnly && !_isPending(wishlist)) return false;
      if (!_matchesQuickFilter(wishlist)) return false;

      if (searchQuery.isNotEmpty &&
          !wishlist.name.toLowerCase().contains(searchQuery)) {
        return false;
      }

      return true;
    }).toList();

    switch (sort.value) {
      case WishlistSort.smallestBudget:
        list.sort(
          (a, b) => a.targetAmount.compareTo(b.targetAmount),
        );
        break;

      case WishlistSort.largestBudget:
        list.sort(
          (a, b) => b.targetAmount.compareTo(a.targetAmount),
        );
        break;

      case WishlistSort.oldest:
        list.sort(
          (a, b) => a.createdAt.compareTo(b.createdAt),
        );
        break;

      case WishlistSort.newest:
        list.sort(
          (a, b) => b.createdAt.compareTo(a.createdAt),
        );
        break;
    }

    return list;
  }

  /// Wishlist yang diarsipkan, terbaru di atas.
  List<Wishlist> get archivedItems {
    final list = items
        .where((wishlist) => wishlist.status == WishlistStatus.archived)
        .toList()
      ..sort(
        (a, b) => b.delayEndsAt.compareTo(a.delayEndsAt),
      );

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

  void setTab(WishlistTab value) {
    tab.value = value;
  }

  void setSort(WishlistSort value) {
    sort.value = value;
  }

  void setQuickFilter(WishlistQuickFilter? value) {
    quickFilter.value = value;
  }

  Future<String?> add(WishlistInput input) {
    return _run(() => _add(input));
  }

  Future<String?> confirmPurchase(String id) {
    return _run(() => _confirm(id));
  }

  Future<String?> archive(String id) {
    return _run(() => _archive(id));
  }

  Future<String?> restore(String id) {
    return _run(() => _restore(id));
  }

  Future<String?> remove(String id) {
    return _run(() => _delete(id));
  }

  Future<String?> setReminder(String id, bool enabled) {
    return _run(
      () => _setReminder(SetReminderParams(id, enabled)),
    );
  }

  Future<String?> _run(
    Future<Either<Failure, Unit>> Function() action,
  ) async {
    final result = await action();
    String? error;

    result.fold(
      (failure) => error = failure.message,
      (_) {},
    );

    if (error != null) {
      debugPrint('❌ [Wishlist] aksi gagal: $error');
      return error;
    }

    await load();
    return null;
  }
}