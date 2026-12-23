import 'dart:io';

import 'package:budgetin_mobile/core/constants/app_constants.dart';
import 'package:budgetin_mobile/features/notification/presentation/controllers/notification_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:get/get.dart';
import 'package:media_store_plus/media_store_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';

import 'firebase_options.dart';

import 'app.dart';

const String kCachedFcmTokenKey = 'budgetin.cached_fcm_token';

// Channel notifikasi dengan importance tinggi (muncul sebagai pop-up + status bar)
const AndroidNotificationChannel kHighChannel = AndroidNotificationChannel(
  'high_importance_channel',
  'Notifikasi Penting',
  description: 'Pengingat masa tunda wishlist dan info penting lainnya',
  importance: Importance.max,
);

// Handler untuk pesan saat app di background/terminated.
// Harus fungsi top-level (bukan di dalam class).
@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  debugPrint('Pesan background: ${message.messageId}');
}

Future<void> _setupNotificationChannel() async {
  final plugin = FlutterLocalNotificationsPlugin();
  await plugin
      .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin
      >()
      ?.createNotificationChannel(kHighChannel);
}

String currentDevicePlatform() {
  if (Platform.isAndroid) return 'android';
  if (Platform.isIOS) return 'ios';
  return Platform.operatingSystem.toLowerCase();
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await dotenv.load(fileName: '.env');
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);

  // Buat channel supaya notif background tampil sebagai pop-up
  await _setupNotificationChannel();

  final prefs = await SharedPreferences.getInstance();
  Get.put<SharedPreferences>(prefs, permanent: true);

  final messaging = FirebaseMessaging.instance;

  await messaging.requestPermission(alert: true, badge: true, sound: true);

  final token = await messaging.getToken();
  debugPrint('FCM Token: $token');
  if (token != null && token.trim().isNotEmpty) {
    await prefs.setString(kCachedFcmTokenKey, token.trim());
  }

  messaging.onTokenRefresh.listen((newToken) async {
    debugPrint('FCM Token refresh: $newToken');
    final cleaned = newToken.trim();
    if (cleaned.isEmpty) return;

    await prefs.setString(kCachedFcmTokenKey, cleaned);

    final hasAuthToken =
        prefs.getString(AppConstants.tokenKey)?.trim().isNotEmpty == true;
    if (hasAuthToken && Get.isRegistered<NotificationController>()) {
      await Get.find<NotificationController>().syncDeviceToken(
        fcmToken: cleaned,
      );
    }
  });

  // Saat app terbuka: tidak menampilkan apa pun (hanya log)
  FirebaseMessaging.onMessage.listen((RemoteMessage message) {
    debugPrint('Foreground: ${message.notification?.title}');
  });

  FirebaseMessaging.onMessageOpenedApp.listen((message) {
    debugPrint('Notifikasi dibuka: ${message.data}');
  });

  await MediaStore.ensureInitialized();
  MediaStore.appFolder = 'Budgetin';

  runApp(const App());
}
