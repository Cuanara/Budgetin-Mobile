import 'package:flutter/foundation.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:get/get.dart';
import 'package:google_sign_in/google_sign_in.dart';

class GoogleSignInCancelled implements Exception {
  const GoogleSignInCancelled();
}

class GoogleAccountProfile {
  const GoogleAccountProfile({this.name, this.email, this.photoUrl});

  final String? name;
  final String? email;
  final String? photoUrl;
}

class GoogleAuthService {
  bool _ready = false;

  /// Profil reaktif agar widget Obx bisa memperbarui nama dan foto.
  static final Rxn<GoogleAccountProfile> profileRx =
      Rxn<GoogleAccountProfile>();

  /// Akses biasa jika tidak membutuhkan pembaruan reaktif.
  static GoogleAccountProfile? get currentProfile => profileRx.value;

  /// Untuk kode lama yang membaca `googleAuth.profile`.
  GoogleAccountProfile? get profile => profileRx.value;

  static void setCurrentProfile(GoogleAccountProfile? value) {
    profileRx.value = value;
  }

  static Future<void>? _initFuture;

  Future<void> _init() {
    return _initFuture ??= _initialize();
  }

  Future<void> _initialize() async {
    final clientId = dotenv.env['GOOGLE_SERVER_CLIENT_ID']?.trim();

    if (clientId == null || clientId.isEmpty) {
      _initFuture = null;
      throw Exception('GOOGLE_SERVER_CLIENT_ID belum diisi di .env');
    }

    await GoogleSignIn.instance.initialize(serverClientId: clientId);
  }

  /// Membuka pemilih akun Google, menyimpan profil, lalu mengembalikan ID token.
  Future<String> getIdToken() async {
    await _init();

    try {
      final account = await GoogleSignIn.instance.authenticate();
      final idToken = account.authentication.idToken;

      if (idToken == null) {
        setCurrentProfile(null);
        throw Exception('Google tidak mengembalikan token. Coba lagi.');
      }

      setCurrentProfile(
        GoogleAccountProfile(
          name: account.displayName,
          email: account.email,
          photoUrl: account.photoUrl,
        ),
      );

      return idToken;
    } on GoogleSignInException catch (e) {
      debugPrint('Google sign-in error: ${e.code} ${e.description ?? ''}');
      setCurrentProfile(null);

      if (e.code == GoogleSignInExceptionCode.canceled) {
        throw const GoogleSignInCancelled();
      }

      throw Exception('Google: ${e.code.name} ${e.description ?? ''}');
    }
  }

  Future<void> signOut() async {
    try {
      await _init();
      await GoogleSignIn.instance.signOut();
    } finally {
      setCurrentProfile(null);
    }
  }
}
