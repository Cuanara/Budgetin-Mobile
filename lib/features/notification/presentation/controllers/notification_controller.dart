import 'dart:async';

import 'package:budgetin_mobile/routes/app_routes.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/usecase/usecase.dart';
import '../../data/services/local_notification_service.dart';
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

  static const _seenIdsKey = 'budgetin.notified_ids';

  final notifications = <AppNotification>[].obs;
  final isLoading = false.obs;
  final errorMessage = RxnString();
  final filter = NotificationFilter.all.obs;

  final Set<String> _seenNotificationIds = <String>{};
  bool _hasInitialFetchCompleted = false;
  Timer? _pollTimer;

  bool get hasUnread => notifications.any((n) => !n.isRead);

  int get unreadCount => notifications.where((n) => !n.isRead).length;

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
          return n.kind == NotificationKind.budgetWarning ||
              n.kind == NotificationKind.budgetRollover;
      }
    }

    return notifications.where(matches).toList();
  }

  @override
  void onInit() {
    super.onInit();
    _initAndLoad();
    _pollTimer = Timer.periodic(const Duration(seconds: 30), (_) {
      load(showLoading: false);
    });
  }

  @override
  void onClose() {
    _pollTimer?.cancel();
    super.onClose();
  }

  Future<void> _initAndLoad() async {
    await LocalNotificationService.instance.init();
    await _loadSeenIds();
    await load(showLoading: true);
    LocalNotificationService.instance.flushPendingNavigation();
  }

  Future<void> _loadSeenIds() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getStringList(_seenIdsKey) ?? const [];
    _seenNotificationIds
      ..clear()
      ..addAll(saved);
  }

  Future<void> _saveSeenIds() async {
    final prefs = await SharedPreferences.getInstance();
    final list = _seenNotificationIds.toList();
    final trimmed = list.length > 200 ? list.sublist(list.length - 200) : list;
    await prefs.setStringList(_seenIdsKey, trimmed);
  }

  void setFilter(NotificationFilter value) => filter.value = value;

  Future<void> load({bool showLoading = true}) async {
    if (showLoading) {
      isLoading.value = true;
    }
    errorMessage.value = null;

    final result = await _getAll(const NoParams());
    await result.fold(
      (failure) async {
        errorMessage.value = failure.message;
      },
      (items) async {
        final sorted = List.of(items)
          ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

        final newlyArrived = <AppNotification>[];
        for (final item in sorted) {
          if (item.id.isNotEmpty && !_seenNotificationIds.contains(item.id)) {
            _seenNotificationIds.add(item.id);
            if (!item.isRead) {
              newlyArrived.add(item);
            }
          }
        }
        notifications.assignAll(sorted);
        _hasInitialFetchCompleted = true;
        await _saveSeenIds();

        for (final item in newlyArrived.take(3)) {
          await LocalNotificationService.instance.showSystemNotification(item);
        }
      },
    );

    if (showLoading) {
      isLoading.value = false;
    }
  }

  Future<void> markAsRead(String id) async {
    final index = notifications.indexWhere((n) => n.id == id);
    if (index == -1 || notifications[index].isRead) return;

    notifications[index] = notifications[index].copyWith(isRead: true);

    final result = await _markRead(id);
    result.fold((_) {
      load(showLoading: false);
    }, (_) {});
  }

  Future<void> markAllAsRead() async {
    if (!hasUnread) return;

    notifications.assignAll(
      notifications.map((n) => n.copyWith(isRead: true)).toList(),
    );

    final result = await _markAllRead(const NoParams());
    result.fold((_) {
      load(showLoading: false);
    }, (_) {});
  }

  Future<void> remove(String id) async {
    final index = notifications.indexWhere((n) => n.id == id);
    if (index == -1) return;

    notifications.removeAt(index);

    final result = await _delete(id);
    result.fold((_) {
      load(showLoading: false);
    }, (_) {});
  }

  /// Klik notifikasi menandai dibaca lalu langsung ke halaman notifikasi tanpa pop-up.
  void open(AppNotification n) {
    markAsRead(n.id);

    if (Get.currentRoute != AppRoutes.notifications) {
      Get.toNamed(AppRoutes.notifications);
    }
  }
}
