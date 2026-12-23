import 'dart:async';

import 'package:budgetin_mobile/core/config/api_endpoint.dart';
import 'package:budgetin_mobile/core/network/dio_client.dart';
import 'package:dartz/dartz.dart' show Either, Unit;
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';

import '../../../../core/errors/failure.dart';
import '../../../../core/usecase/usecase.dart';
import '../../../dashboard/presentation/controllers/dashboard_controller.dart';
import '../../../history/presentation/controllers/history_controller.dart';
import '../../../notification/data/services/local_notification_service.dart';
import '../../../notification/domain/entities/app_notification.dart';
import '../../../notification/presentation/controllers/notification_controller.dart';
import '../../../savings/domain/usecases/get_savings_usecase.dart';
import '../../../savings/presentation/controllers/savings_controller.dart';
import '../../../transactions/presentation/controllers/transaction_controller.dart';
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

enum WishlistQuickFilter { delayPending, delayFinished, achieved, notAchieved }

enum WishlistSort { smallestBudget, largestBudget, oldest, newest }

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
    this._getSavings,
  );

  final GetWishlistsUseCase _getAll;
  final GetWishlistByIdUseCase _getById;
  final AddWishlistUseCase _add;
  final ConfirmWishlistPurchaseUseCase _confirm;
  final ArchiveWishlistUseCase _archive;
  final DeleteWishlistUseCase _delete;
  final SetWishlistReminderUseCase _setReminder;
  final RestoreWishlistUseCase _restore;

  /// Mengambil target tabungan, termasuk saldo target Wishlist.
  final GetSavingsUseCase _getSavings;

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

  /// Menyimpan sisa hari masa tunda saat wishlist diarsipkan sebelum masa tunda selesai.
  final pausedRemainingDays = <String, int>{}.obs;

  /// Wishlist yang sudah berhasil ditambahkan ke Tabungan pada sesi ini.
  final addedToSavingsIds = <String>{}.obs;

  /// Mode hanya menampilkan Wishlist yang menunggu keputusan.
  final onlyPending = false.obs;

  /// Saldo dari target tabungan Wishlist.
  final savingsBalance = 0.obs;

  List<Wishlist> get _activeItems {
    return items
        .where(
          (wishlist) =>
              wishlist.status == WishlistStatus.active &&
              !addedToSavingsIds.contains(wishlist.id),
        )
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
    addedToSavingsIds.refresh();
  }

  Wishlist? byId(String id) {
    for (final wishlist in items) {
      if (wishlist.id == id) return wishlist;
    }
    return null;
  }

  Wishlist _withSharedSavingsBalance(Wishlist wishlist, int balance) {
    if (wishlist.status != WishlistStatus.active) {
      return wishlist;
    }

    return wishlist.copyWith(savedAmount: balance);
  }

  void _applySharedSavingsBalanceToItems() {
    final balance = savingsBalance.value;
    items.assignAll(
      items.map((w) => _withSharedSavingsBalance(w, balance)).toList(),
    );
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
          debugPrint('❌ [Wishlist] detail gagal: ${failure.message}');
        },
        (wishlist) {
          final displayedWishlist = _withSharedSavingsBalance(
            wishlist,
            savingsBalance.value,
          );

          detail = displayedWishlist;
          _upsertWishlist(displayedWishlist);

          debugPrint('✅ [Wishlist] detail berhasil: ${wishlist.id}');
        },
      );

      return detail;
    } finally {
      isDetailLoading.value = false;
    }
  }

  void _upsertWishlist(Wishlist wishlist) {
    final displayedWishlist = _withSharedSavingsBalance(
      wishlist,
      savingsBalance.value,
    );
    final index = items.indexWhere((item) => item.id == displayedWishlist.id);

    if (index == -1) {
      items.add(displayedWishlist);
    } else {
      items[index] = displayedWishlist;
    }
  }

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

  /// Total target semua wishlist aktif dikurangi saldo tabungan Wishlist.
  int get needMore {
    final totalTarget = _activeItems.fold<int>(
      0,
      (total, wishlist) => total + wishlist.targetAmount,
    );

    final remaining = totalTarget - savingsBalance.value;
    return remaining > 0 ? remaining : 0;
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

  List<Wishlist> get visible {
    final status = tab.value == WishlistTab.active
        ? WishlistStatus.active
        : WishlistStatus.archived;

    final searchQuery = query.value.trim().toLowerCase();
    final pendingOnly = status == WishlistStatus.active && focusPending;

    final list = items.where((wishlist) {
      if (wishlist.status != status) return false;
      if (status == WishlistStatus.active &&
          addedToSavingsIds.contains(wishlist.id)) {
        return false;
      }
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
        list.sort((a, b) => a.targetAmount.compareTo(b.targetAmount));
        break;

      case WishlistSort.largestBudget:
        list.sort((a, b) => b.targetAmount.compareTo(a.targetAmount));
        break;

      case WishlistSort.oldest:
        list.sort((a, b) => a.createdAt.compareTo(b.createdAt));
        break;

      case WishlistSort.newest:
        list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
        break;
    }

    return list;
  }

  List<Wishlist> get archivedItems {
    final list =
        items
            .where((wishlist) => wishlist.status == WishlistStatus.archived)
            .toList()
          ..sort((a, b) => b.delayEndsAt.compareTo(a.delayEndsAt));

    return list;
  }

  @override
  void onInit() {
    super.onInit();
    load();
  }

  int _readSavedAmount(dynamic target) {
    try {
      final dynamic raw = target.saved;
      if (raw is int) return raw;
      if (raw is num) return raw.round();
      if (raw is String) return int.tryParse(raw.replaceAll('.', '')) ?? 0;
    } catch (_) {}
    return 0;
  }

  /// Saldo wallet "Wishlist" (`GET /api/wallets`), tempat uang wishlist
  /// disimpan server. Null kalau gagal dimuat atau wallet-nya tidak ada.
  Future<int?> _wishlistWalletBalance() async {
    try {
      final response = await Get.find<DioClient>().dio.get<dynamic>(
        ApiEndpoint.wallets,
      );
      final dynamic body = response.data;
      final dynamic rows = body is Map ? body['data'] : body;
      if (rows is! List) return null;

      for (final row in rows) {
        if (row is Map &&
            row['name']?.toString().trim().toLowerCase() == 'wishlist') {
          final balance = double.tryParse('${row['balance']}');
          debugPrint('👛 [Wishlist] saldo wallet Wishlist: $balance');
          return balance?.round();
        }
      }
    } catch (error) {
      debugPrint('⚠️ [Wishlist] gagal memuat wallet: $error');
    }
    return null;
  }

  Future<void> load() async {
    isLoading.value = true;
    errorMessage.value = null;

    try {
      final results = await Future.wait<dynamic>([
        _getAll(const NoParams()),
        _getSavings(const NoParams()),
      ]);

      final wishlistsResult = results[0] as Either<Failure, List<Wishlist>>;
      final dynamic savingsResult = results[1];

      var resolvedBalance = savingsBalance.value;

      if (savingsResult != null) {
        (savingsResult as dynamic).fold(
          (failure) {
            debugPrint('❌ [Wishlist] gagal memuat saldo: ${failure.message}');
          },
          (data) {
            final List<dynamic> rawTargets =
                (data.targets as List<dynamic>? ?? const <dynamic>[]);

            final wishlistTargets = rawTargets
                .where(
                  (target) =>
                      target.isWishlist == true ||
                      target.name?.toString().trim().toLowerCase() ==
                          'wishlist',
                )
                .toList();

            if (wishlistTargets.isEmpty) {
              resolvedBalance = 0;
            } else {
              resolvedBalance = wishlistTargets.fold<int>(
                0,
                (int sum, dynamic target) => sum + _readSavedAmount(target),
              );
            }
          },
        );
      }

      // Saldo wallet didahulukan, target tabungan hanya cadangan.
      resolvedBalance = await _wishlistWalletBalance() ?? resolvedBalance;
      savingsBalance.value = resolvedBalance;

      wishlistsResult.fold(
        (failure) {
          errorMessage.value = failure.message;
          debugPrint('❌ [Wishlist] load gagal: ${failure.message}');
        },
        (data) {
          final merged = data
              .map((w) => _withSharedSavingsBalance(w, resolvedBalance))
              .toList();
          items.assignAll(merged);
          debugPrint('✅ [Wishlist] load: ${merged.length} item');
        },
      );
    } catch (error) {
      debugPrint('❌ [Wishlist] error saat load: $error');
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> refreshSavingsBalance() async {
    final walletBalance = await _wishlistWalletBalance();
    if (walletBalance != null) {
      savingsBalance.value = walletBalance;
      _applySharedSavingsBalanceToItems();
      return;
    }

    try {
      final result = await _getSavings(const NoParams());

      result.fold(
        (failure) {
          debugPrint('❌ [Wishlist] gagal memuat saldo: ${failure.message}');
        },
        (data) {
          final List<dynamic> rawTargets =
              (data.targets as List<dynamic>? ?? const <dynamic>[]);

          final wishlistTargets = rawTargets
              .where(
                (target) =>
                    target.isWishlist == true ||
                    target.name?.toString().trim().toLowerCase() == 'wishlist',
              )
              .toList();

          if (wishlistTargets.isEmpty) {
            savingsBalance.value = 0;
            _applySharedSavingsBalanceToItems();
            return;
          }

          final total = wishlistTargets.fold<int>(
            0,
            (int sum, dynamic target) => sum + _readSavedAmount(target),
          );

          savingsBalance.value = total;
          _applySharedSavingsBalanceToItems();
        },
      );
    } catch (error) {
      debugPrint('❌ [Wishlist] error saat memuat saldo tabungan: $error');
    }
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

  Future<String?> add(WishlistInput input) async {
    final oldIds = items.map((w) => w.id).toSet();
    final error = await _run(() => _add(input));

    if (error == null) {
      // Tidak ditunggu supaya dialog "tersimpan" langsung muncul.
      for (final wishlist in items.where((w) => !oldIds.contains(w.id))) {
        unawaited(_notifyDelayStarted(wishlist));
      }
    }
    return error;
  }

  /// Notifikasi "masa tunda dimulai" untuk wishlist yang baru ditambahkan.
  Future<void> _notifyDelayStarted(Wishlist wishlist) async {
    if (wishlist.isDelayOver) return;

    try {
      final item = AppNotification(
        id: '${NotificationController.localPrefix}${wishlist.id}',
        kind: NotificationKind.delayStarted,
        title: 'Masa Tunda Dimulai',
        message:
            '“${wishlist.name}” masuk wishlist. Masa tunda '
            '${wishlist.remainingDelayDays} hari ke depan sudah dimulai.',
        createdAt: DateTime.now(),
        wishlistId: wishlist.id,
      );

      await LocalNotificationService.instance.init();

      if (Get.isRegistered<NotificationController>()) {
        final notifications = Get.find<NotificationController>();
        // Notifikasi baru dari server otomatis ditampilkan oleh load().
        await notifications.load(showLoading: false);

        final sentByServer = notifications.notifications.any(
          (n) =>
              !n.id.startsWith(NotificationController.localPrefix) &&
              n.kind == NotificationKind.delayStarted &&
              (n.wishlistId == wishlist.id ||
                  DateTime.now().difference(n.createdAt).inMinutes.abs() < 2),
        );
        if (!sentByServer) await notifications.addLocal(item);
      } else {
        await NotificationController.saveLocal(item);
        await LocalNotificationService.instance.showSystemNotification(item);
      }
    } catch (error) {
      debugPrint('⚠️ [Wishlist] notifikasi masa tunda gagal: $error');
    }
  }

  Future<String?> confirmPurchase(String id) async {
    final error = await _run(() => _confirm(id));
    if (error == null) await _refreshAfterPurchase();
    return error;
  }

  /// Pembelian mengubah saldo dan riwayat, jadi layar lain ikut dimuat ulang.
  Future<void> _refreshAfterPurchase() async {
    Future<void> safely(String label, Future<void> Function() action) async {
      try {
        await action();
      } catch (error) {
        debugPrint('⚠️ [Wishlist] refresh $label gagal: $error');
      }
    }

    // loadRecent() sekaligus memuat ulang Budget.
    if (Get.isRegistered<TransactionController>()) {
      await safely('riwayat', Get.find<TransactionController>().loadRecent);
    }

    if (Get.isRegistered<HistoryController>()) {
      await safely(
        'halaman Riwayat',
        () => Get.find<HistoryController>().load(silent: true),
      );
    }

    if (Get.isRegistered<DashboardController>()) {
      await safely('Dashboard', Get.find<DashboardController>().refreshAll);
    }

    if (Get.isRegistered<SavingsController>()) {
      await safely(
        'Tabungan',
        () => Get.find<SavingsController>().load(silent: true),
      );
    }
  }

  /// Mengarsipkan wishlist dan menghentikan/menjeda masa tunda jika belum selesai.
  Future<String?> archiveWishlist(Wishlist wishlist) {
    if (!wishlist.isDelayOver) {
      pausedRemainingDays[wishlist.id] = wishlist.remainingDelayDays;
    }
    return _run(() => _archive(wishlist.id));
  }

  Future<String?> archive(String id) {
    final target = byId(id);
    if (target != null && !target.isDelayOver) {
      pausedRemainingDays[id] = target.remainingDelayDays;
    }
    return _run(() => _archive(id));
  }

  Future<String?> restore(String id) async {
    final result = await _run(() => _restore(id));
    if (result == null) {
      pausedRemainingDays.remove(id);
    }
    return result;
  }

  Future<String?> remove(String id) async {
    pausedRemainingDays.remove(id);
    addedToSavingsIds.remove(id);
    return _run(() => _delete(id));
  }

  Future<String?> setReminder(String id, bool enabled) {
    return _run(() => _setReminder(SetReminderParams(id, enabled)));
  }

  Future<String?> _run(Future<Either<Failure, Unit>> Function() action) async {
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