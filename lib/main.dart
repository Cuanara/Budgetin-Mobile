import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';

import 'firebase_options.dart';

import 'app.dart';

// Handler untuk pesan saat app di background/terminated.
// Harus fungsi top-level (bukan di dalam class).
@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  debugPrint('Pesan background: ${message.messageId}');
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);

  final messaging = FirebaseMessaging.instance;

  // Pasang listener DULU sebelum register()
  messaging.onRegistered.listen((String installationId) {
    debugPrint('FCM Installation ID: $installationId');
    // TODO: kirim installationId ke backend Budgetin saat login kirim ke POST /api/
  }, onError: (err) => debugPrint('Gagal mendapat FID: $err'));

  // Daftarkan perangkat (sekaligus meminta izin notifikasi)
  await messaging.register();

  FirebaseMessaging.onMessage.listen((RemoteMessage message) {
    debugPrint('Foreground: ${message.notification?.title}');
  });

  FirebaseMessaging.onMessageOpenedApp.listen((message) {
    debugPrint('Notifikasi dibuka: ${message.data}');
  });

  await dotenv.load(fileName: '.env');

  final prefs = await SharedPreferences.getInstance();
  Get.put<SharedPreferences>(prefs, permanent: true);

  runApp(const App());
}
