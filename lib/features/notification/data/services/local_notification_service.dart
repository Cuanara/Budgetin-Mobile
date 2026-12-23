import 'dart:convert';
import 'dart:io';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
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
  Map<String, dynamic>? _pendingTap;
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
        onDidReceiveNotificationResponse: _openFromResponse,
      );

      final androidImpl = _local.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      await androidImpl?.createNotificationChannel(_channel);
      await androidImpl?.requestNotificationsPermission();

      // App tertutup total, dibuka dari notifikasi FCM.
      final initialMessage = await messaging.getInitialMessage();
      if (initialMessage != null) {
        _openFromMessage(initialMessage);
      }

      // App tertutup total, dibuka dari notifikasi lokal.
      final launch = await _local.getNotificationAppLaunchDetails();
      final response = launch?.notificationResponse;
      if ((launch?.didNotificationLaunchApp ?? false) && response != null) {
        _openFromResponse(response);
      }

      // App di background.
      FirebaseMessaging.onMessageOpenedApp.listen(_openFromMessage);

      // Saat app terbuka, FCM tidak menampilkan notif sendiri,
      // jadi kita tampilkan sebagai notifikasi sistem.
      FirebaseMessaging.onMessage.listen((RemoteMessage message) {
        _show(
          title: _titleOf(message),
          body: _bodyOf(message),
          data: message.data,
        );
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

  /// Menjalankan ketukan notif yang tertunda (app baru dibuka / masih splash).
  void flushPendingNavigation() {
    final pending = _pendingTap;
    if (pending == null) return;
    _pendingTap = null;
    _openPage(pending);
  }

  Future<void> showSystemNotification(AppNotification item) async {
    await _show(
      title: item.title,
      body: item.message,
      // Dipakai untuk menentukan halaman tujuan saat notif diketuk.
      data: {'type': item.kind.name, 'wishlist_id': item.wishlistId},
    );
  }

  // Dipertahankan supaya pemanggil lama tidak error,
  // tapi sekarang menampilkan notifikasi sistem, bukan snackbar.
  void showBannerAlert({
    required String title,
    required String message,
  }) {
    _show(title: title, body: message);
  }

  Future<void> _show({
    required String title,
    required String body,
    Map<String, dynamic> data = const {},
  }) async {
    try {
      await _local.show(
        id: DateTime.now().millisecondsSinceEpoch ~/ 1000,
        title: title,
        body: body,
        // Dibawa sampai notifikasi diketuk.
        payload: jsonEncode(data),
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

  String _titleOf(RemoteMessage message) {
    return message.notification?.title ??
        message.data['title']?.toString() ??
        'Notifikasi Budgetin';
  }

  String _bodyOf(RemoteMessage message) {
    return message.notification?.body ??
        message.data['body']?.toString() ??
        '';
  }

  /// Android bisa menyerahkan lagi ketukan notif yang lama saat app dibuka
  /// ulang. Ketukan yang sudah pernah diproses dicatat di file supaya
  /// tidak dijalankan dua kali.
  bool _isAlreadyHandled(String key) {
    try {
      final file = File('${Directory.systemTemp.path}/notif_taps.txt');
      final keys = file.existsSync() ? file.readAsLinesSync() : <String>[];
      if (keys.contains(key)) return true;

      keys.add(key);
      // Cukup simpan 50 terakhir.
      final start = keys.length > 50 ? keys.length - 50 : 0;
      file.writeAsStringSync(keys.sublist(start).join('\n'));
    } catch (e) {
      debugPrint('⚠️ [Notif] gagal mencatat ketukan: $e');
    }
    return false;
  }

  void _openFromMessage(RemoteMessage message) {
    final id = message.messageId;
    if (id != null && _isAlreadyHandled('fcm:$id')) return;

    _openPage(message.data);
  }

  void _openFromResponse(NotificationResponse response) {
    final payload = response.payload;
    if (_isAlreadyHandled('local:${response.id}:$payload')) return;

    var data = <String, dynamic>{};

    try {
      final decoded = jsonDecode(payload ?? '');
      if (decoded is Map) data = Map<String, dynamic>.from(decoded);
    } on FormatException {
      // Payload kosong: diabaikan di _openPage.
    }

    _openPage(data);
  }

  /// Navigator belum siap, atau user belum sampai di dalam aplikasi.
  bool get _isAppNotReady {
    if (Get.key.currentState == null) return true;

    return const [
      '',
      '/',
      AppRoutes.splash,
      AppRoutes.onboarding,
      AppRoutes.login,
    ].contains(Get.currentRoute);
  }

  /// Pindah ke halaman yang sesuai. Popup dibuka oleh halaman tujuan
  /// berdasarkan `arguments`.
  void _openPage(Map<String, dynamic> data) {
    if (_isAppNotReady) {
      _pendingTap = data;
      return;
    }

    debugPrint('🔔 [Notif] diketuk, data=$data');

    // "delay_ended", "delayEnded", "Delay-Ended" dianggap sama.
    final type = (data['type'] ?? data['kind'] ?? '')
        .toString()
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z]'), '');
    final wishlistId =
        (data['wishlist_id'] ?? data['wishlistId'])?.toString();

    // Tanpa "type" tidak ada tujuan yang jelas: biarkan app di halaman
    // yang sekarang, jangan lempar ke halaman notifikasi setelah splash.
    if (type.isEmpty) return;

    bool has(List<String> words) => words.any(type.contains);

    if (has(['budget', 'rollover'])) {
      final isLeftover = has(['rollover', 'remain', 'sisa', 'left']);
      _goTo(
        AppRoutes.budget,
        isLeftover ? {'popup': 'rollover'} : null,
      );
      return;
    }

    String? popup;
    if (has(['balance', 'saldo'])) {
      popup = 'balanceEnough';
    } else if (has(['delay']) &&
        has(['end', 'finish', 'done', 'over', 'selesai', 'berakhir'])) {
      popup = 'delayEnded';
    }

    if (popup != null || has(['wishlist', 'delay', 'daybefore'])) {
      _goTo(
        AppRoutes.wishlist,
        popup != null && wishlistId != null
            ? {'wishlistId': wishlistId, 'popup': popup}
            : null,
      );
      return;
    }

    _goTo(AppRoutes.notifications, null);
  }

  void _goTo(String route, Map<String, dynamic>? arguments) {
    // preventDuplicates: false supaya popup tetap muncul walaupun
    // user sedang berada di halaman tujuan.
    Get.toNamed<dynamic>(
      route,
      arguments: arguments,
      preventDuplicates: false,
    );
  }
}