import 'dart:io';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:get/get.dart';

import '../../../../routes/app_routes.dart';
import '../../domain/entities/app_notification.dart';

class LocalNotificationService {
  LocalNotificationService._();
  static final LocalNotificationService instance =
      LocalNotificationService._();

  // Ikon kecil notifikasi. Ganti ke '@drawable/ic_notification'
  // setelah file ic_notification.png (putih transparan) dibuat.
  static const String _smallIcon = '@mipmap/ic_launcher';

  static const AndroidNotificationChannel _channel = AndroidNotificationChannel(
    'high_importance_channel',
    'Notifikasi Penting',
    description: 'Pengingat masa tunda wishlist dan info penting lainnya',
    importance: Importance.max,
  );

  final FlutterLocalNotificationsPlugin _local =
      FlutterLocalNotificationsPlugin();

  bool _initialized = false;
  bool _pendingOpenNotifications = false;
  Future<void> Function(String token, String platform)? _onTokenReady;

  Future<void> init({
    Future<void> Function(String token, String platform)? onTokenReady,
  }) async {
    if (onTokenReady != null) {
      _onTokenReady = onTokenReady;
    }

    if (_initialized) {
      await syncDeviceToken();
      flushPendingNavigation();
      return;
    }

    try {
      final messaging = FirebaseMessaging.instance;
      await messaging.requestPermission(
        alert: true,
        badge: true,
        sound: true,
      );

      // Setup local notifications + channel
      await _local.initialize(
        settings: const InitializationSettings(
          android: AndroidInitializationSettings(_smallIcon),
        ),
        onDidReceiveNotificationResponse: (_) {
          _navigateToNotificationsPage();
        },
      );

      final androidImpl = _local.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      await androidImpl?.createNotificationChannel(_channel);
      await androidImpl?.requestNotificationsPermission();

      final initialMessage = await messaging.getInitialMessage();
      if (initialMessage != null) {
        _pendingOpenNotifications = true;
      }

      FirebaseMessaging.onMessageOpenedApp.listen((_) {
        _navigateToNotificationsPage();
      });

      // Saat app terbuka, FCM tidak menampilkan notif sendiri,
      // jadi kita tampilkan sebagai notifikasi sistem.
      FirebaseMessaging.onMessage.listen((RemoteMessage message) {
        final title = message.notification?.title ?? 'Notifikasi Budgetin';
        final body = message.notification?.body ?? '';
        _show(title: title, body: body);
      });

      messaging.onTokenRefresh.listen((newToken) {
        _sendToken(newToken);
      });

      await syncDeviceToken();
    } catch (e) {
      debugPrint('⚠️ [PushNotification] init gagal: $e');
    }

    _initialized = true;
    flushPendingNavigation();
  }

  Future<void> syncDeviceToken() async {
    try {
      final token = await FirebaseMessaging.instance.getToken();
      if (token != null && token.trim().isNotEmpty) {
        await _sendToken(token.trim());
      }
    } catch (e) {
      debugPrint('⚠️ [PushNotification] ambil FCM token gagal: $e');
    }
  }

  Future<void> _sendToken(String token) async {
    final callback = _onTokenReady;
    if (callback == null) return;

    final platform = Platform.isIOS ? 'ios' : 'android';
    await callback(token, platform);
  }

  void flushPendingNavigation() {
    if (!_pendingOpenNotifications) return;
    _pendingOpenNotifications = false;
    _navigateToNotificationsPage();
  }

  Future<void> showSystemNotification(AppNotification item) async {
    await _show(title: item.title, body: item.message);
  }

  // Dipertahankan supaya pemanggil lama tidak error,
  // tapi sekarang menampilkan notifikasi sistem, bukan snackbar.
  void showBannerAlert({
    required String title,
    required String message,
  }) {
    _show(title: title, body: message);
  }

  Future<void> _show({required String title, required String body}) async {
    try {
      await _local.show(
        id: DateTime.now().millisecondsSinceEpoch ~/ 1000,
        title: title,
        body: body,
        notificationDetails: NotificationDetails(
          android: AndroidNotificationDetails(
            _channel.id,
            _channel.name,
            channelDescription: _channel.description,
            importance: Importance.max,
            priority: Priority.high,
            icon: _smallIcon,
            styleInformation: BigTextStyleInformation(body),
          ),
        ),
      );
    } catch (e) {
      debugPrint('⚠️ [LocalNotification] gagal menampilkan notif: $e');
    }
  }

  void _navigateToNotificationsPage() {
    try {
      if (Get.key.currentState == null) {
        _pendingOpenNotifications = true;
        return;
      }
      if (Get.currentRoute != AppRoutes.notifications) {
        Get.toNamed(AppRoutes.notifications);
      }
    } catch (_) {
      _pendingOpenNotifications = true;
    }
  }
}