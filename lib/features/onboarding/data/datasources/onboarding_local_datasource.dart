import 'package:shared_preferences/shared_preferences.dart';

/// Menyimpan apakah onboarding sudah pernah dilihat.
class OnboardingLocalDataSource {
  OnboardingLocalDataSource(this.prefs);

  final SharedPreferences prefs;

  static const _key = 'onboarding_done';

  bool get isCompleted => prefs.getBool(_key) ?? false;

  Future<void> complete() => prefs.setBool(_key, true);

  /// Untuk tes: tampilkan onboarding lagi.
  Future<void> reset() => prefs.remove(_key);
}