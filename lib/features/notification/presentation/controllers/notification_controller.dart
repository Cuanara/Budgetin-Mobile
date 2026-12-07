import 'package:budgetin_mobile/routes/app_routes.dart';
import 'package:get/get.dart';

import '../../../../core/usecase/usecase.dart';
import '../../domain/entities/app_notification.dart';
import '../../domain/usecases/delete_notification_usecase.dart';
import '../../domain/usecases/get_notifications_usecase.dart';
import '../../domain/usecases/mark_all_notifications_read_usecase.dart';
import '../../domain/usecases/mark_notification_read_usecase.dart';

enum NotificationFilter { all, unread, delay, balance, transaction, budget }

class NotificationController extends GetxController {
  NotificationController(
    this._getAll,
    this._markRead,
    this._markAllRead,
    this._delete,
  );

  final GetNotificationsUseCase _getAll;
  final MarkNotificationReadUseCase _markRead;
  final MarkAllNotificationsReadUseCase _markAllRead;
  final DeleteNotificationUseCase _delete;

  final notifications = <AppNotification>[].obs;
  final isLoading = false.obs;
  final errorMessage = RxnString();
  final filter = NotificationFilter.all.obs;

  /// Dipakai lonceng untuk menampilkan titik hijau.
  bool get hasUnread => notifications.any((n) => !n.isRead);

  int get unreadCount => notifications.where((n) => !n.isRead).length;

  /// Daftar setelah difilter (dipakai halaman notifikasi).
  List<AppNotification> get filtered {
    bool matches(AppNotification n) {
      switch (filter.value) {
        case NotificationFilter.all:
          return true;
        case NotificationFilter.unread:
          return !n.isRead;
        case NotificationFilter.delay:
          return n.kind == NotificationKind.delayStarted ||
              n.kind == NotificationKind.delayEnded ||
              n.kind == NotificationKind.dayBeforeReminder;
        case NotificationFilter.balance:
          return n.kind == NotificationKind.balanceEnough;
        case NotificationFilter.transaction:
          return n.kind == NotificationKind.transactionSuccess;
        case NotificationFilter.budget:
          return n.kind == NotificationKind.budgetWarning;
      }
    }

    return notifications.where(matches).toList();
  }

  @override
  void onInit() {
    super.onInit();
    load();
  }

  void setFilter(NotificationFilter value) => filter.value = value;

  Future<void> load() async {
    isLoading.value = true;
    errorMessage.value = null;

    final result = await _getAll(const NoParams());
    result.fold(
      (failure) {
        errorMessage.value = failure.message;
      },
      (items) {
        final sorted = List.of(items)
          ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
        notifications.assignAll(sorted);
      },
    );

    isLoading.value = false;
  }

  Future<void> markAsRead(String id) async {
    final index = notifications.indexWhere((n) => n.id == id);
    if (index == -1 || notifications[index].isRead) return;

    notifications[index] = notifications[index].copyWith(isRead: true);

    final result = await _markRead(id);
    result.fold((_) {
      load(); // gagal: ambil ulang supaya sesuai server
    }, (_) {});
  }

  Future<void> markAllAsRead() async {
    if (!hasUnread) return;

    notifications.assignAll(
      notifications.map((n) => n.copyWith(isRead: true)).toList(),
    );

    final result = await _markAllRead(const NoParams());
    result.fold((_) {
      load();
    }, (_) {});
  }

  Future<void> remove(String id) async {
    final index = notifications.indexWhere((n) => n.id == id);
    if (index == -1) return;

    notifications.removeAt(index);

    final result = await _delete(id);
    result.fold((_) {
      load(); // gagal: kembalikan sesuai server
    }, (_) {});
  }

  /// Dipanggil saat notifikasi diklik: tandai dibaca lalu buka wishlist terkait.
  void open(AppNotification n) {
    markAsRead(n.id);

    final wishlistId = n.wishlistId;
    if (wishlistId == null) return;

    String? popup;
    switch (n.kind) {
      case NotificationKind.delayEnded:
        popup = 'delayEnded';
      case NotificationKind.balanceEnough:
        popup = 'balanceEnough';
      default:
        popup = null;
    }

    final args = {'wishlistId': wishlistId, if (popup != null) 'popup': popup};

    if (Get.currentRoute == AppRoutes.wishlist) {
      Get.offNamed(AppRoutes.wishlist, arguments: args);
    } else {
      Get.toNamed(AppRoutes.wishlist, arguments: args);
    }
  }
}
