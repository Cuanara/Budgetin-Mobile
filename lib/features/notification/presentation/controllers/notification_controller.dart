import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:budgetin_mobile/features/notification/domain/repositories/notification_repository.dart';
import 'package:budgetin_mobile/routes/app_routes.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/usecase/usecase.dart';
import '../../../../shared/widgets/app_toast.dart';
import '../../../profile/presentation/controllers/profile_controller.dart';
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
  static const _cachedFcmTokenKey = 'budgetin.cached_fcm_token';

  /// Awalan id notifikasi yang dibuat aplikasi (tidak ada di server).
  static const localPrefix = 'delay-started-';

  final notifications = <AppNotification>[].obs;
  final isLoading = false.obs;
  final errorMessage = RxnString();
  final filter = NotificationFilter.all.obs;

  final Set<String> _seenNotificationIds = <String>{};
  Timer? _pollTimer;

  // Disimpan per akun supaya tidak terbawa ke akun lain.
  static String get _localKey {
    final userId = Get.isRegistered<ProfileController>()
        ? Get.find<ProfileController>().profile.value?.id ?? ''
        : '';
    return 'budgetin.local_notifications.$userId';
  }

  static Future<List<AppNotification>> _readLocal() async {
    final prefs = await SharedPreferences.getInstance();
    final items = <AppNotification>[];

    for (final raw in prefs.getStringList(_localKey) ?? const <String>[]) {
      try {
        final map = jsonDecode(raw) as Map<String, dynamic>;
        items.add(
          AppNotification(
            id: map['id'] as String,
            kind: NotificationKind.delayStarted,
            title: map['title'] as String,
            message: map['message'] as String,
            createdAt: DateTime.parse(map['createdAt'] as String),
            isRead: map['isRead'] == true,
            wishlistId: map['wishlistId'] as String?,
          ),
        );
      } catch (_) {}
    }
    return items;
  }

  static Future<void> _writeLocal(List<AppNotification> items) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_localKey, [
      for (final n in items.take(50))
        jsonEncode({
          'id': n.id,
          'title': n.title,
          'message': n.message,
          'createdAt': n.createdAt.toIso8601String(),
          'isRead': n.isRead,
          'wishlistId': n.wishlistId,
        }),
    ]);
  }

  /// Menyimpan notifikasi buatan aplikasi. Bisa dipanggil walaupun
  /// controller ini belum dibuat.
  static Future<void> saveLocal(AppNotification item) async {
    final local = await _readLocal();
    local.removeWhere((n) => n.id == item.id);
    await _writeLocal([item, ...local]);

    // Ditandai sudah tampil supaya load() tidak memunculkannya dua kali.
    final prefs = await SharedPreferences.getInstance();
    final seen = prefs.getStringList(_seenIdsKey) ?? <String>[];
    if (!seen.contains(item.id)) {
      await prefs.setStringList(_seenIdsKey, [...seen, item.id]);
    }
  }

  /// Menyimpan, memasukkan ke daftar, lalu menampilkannya di HP.
  Future<void> addLocal(AppNotification item) async {
    await saveLocal(item);
    _seenNotificationIds.add(item.id);

    notifications.removeWhere((n) => n.id == item.id);
    notifications.insert(0, item);

    await LocalNotificationService.instance.showSystemNotification(item);
  }

  bool get hasUnread => notifications.any((n) => !n.isRead);

  int get unreadCount => notifications.where((n) => !n.isRead).length;

  String _detectPlatform() {
    if (GetPlatform.isAndroid) return 'android';
    if (GetPlatform.isIOS) return 'ios';
    return Platform.operatingSystem.toLowerCase();
  }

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

  /// Data akun hanya boleh diminta kalau token login tersimpan.
  bool get _isLoggedIn {
    final token = Get.find<SharedPreferences>().getString(AppConstants.tokenKey);
    return token != null && token.trim().isNotEmpty;
  }

  Future<void> load({bool showLoading = true}) async {
    // Belum login: jangan panggil server (401 akan melempar user ke Login).
    if (!_isLoggedIn) {
      notifications.clear();
      isLoading.value = false;
      return;
    }

    if (showLoading) {
      isLoading.value = true;
    }
    errorMessage.value = null;

    final result = await _getAll(const NoParams());
    await result.fold(
      (failure) async {
        errorMessage.value = failure.message;
        // Notifikasi lokal tetap tampil walaupun server gagal dihubungi.
        final known = notifications.map((n) => n.id).toSet();
        final local = (await _readLocal()).where((l) => !known.contains(l.id));
        notifications.assignAll(
          [...notifications, ...local]
            ..sort((a, b) => b.createdAt.compareTo(a.createdAt)),
        );
      },
      (items) async {
        // Gabungkan notifikasi lokal, kecuali yang sudah dikirim server.
        final local = (await _readLocal()).where(
          (l) => !items.any(
            (s) =>
                s.kind == NotificationKind.delayStarted &&
                s.wishlistId == l.wishlistId,
          ),
        );
        final sorted = [...items, ...local]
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

    if (id.startsWith(localPrefix)) {
      final local = await _readLocal();
      await _writeLocal([
        for (final n in local) n.id == id ? n.copyWith(isRead: true) : n,
      ]);
      return;
    }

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

    final local = await _readLocal();
    await _writeLocal([for (final n in local) n.copyWith(isRead: true)]);

    final result = await _markAllRead(const NoParams());
    result.fold((_) {
      load(showLoading: false);
    }, (_) {});
  }

  Future<void> remove(String id) async {
    final index = notifications.indexWhere((n) => n.id == id);
    if (index == -1) return;

    notifications.removeAt(index);

    if (id.startsWith(localPrefix)) {
      final local = await _readLocal();
      await _writeLocal(local.where((n) => n.id != id).toList());
      return;
    }

    final result = await _delete(id);
    result.fold((failure) {
      AppToast.error(failure.message);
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

  Future<void> syncDeviceToken({String? fcmToken}) async {
    final prefs = Get.isRegistered<SharedPreferences>()
        ? Get.find<SharedPreferences>()
        : await SharedPreferences.getInstance();

    final resolvedToken = (fcmToken ?? prefs.getString(_cachedFcmTokenKey))
        ?.trim();
    if (resolvedToken == null || resolvedToken.isEmpty) return;

    await prefs.setString(_cachedFcmTokenKey, resolvedToken);

    if (!Get.isRegistered<NotificationRepository>()) return;
    final repo = Get.find<NotificationRepository>();
    await repo.registerDeviceToken(
      token: resolvedToken,
      platform: _detectPlatform(),
    );
  }
}