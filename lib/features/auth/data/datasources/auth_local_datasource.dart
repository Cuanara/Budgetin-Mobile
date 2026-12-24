import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/constants/app_constants.dart';

abstract class AuthLocalDataSource {
  Future<void> saveToken(String token);
  Future<String?> getToken();
  Future<void> clearToken();
  Future<void> saveRefreshToken(String token);
  Future<String?> getRefreshToken();
}

class AuthLocalDataSourceImpl implements AuthLocalDataSource {
  AuthLocalDataSourceImpl(this.prefs);

  final SharedPreferences prefs;

  @override
  Future<void> saveToken(String token) async {
    await prefs.setString(AppConstants.tokenKey, token);
  }

  @override
  Future<String?> getToken() async {
    final token = prefs.getString(AppConstants.tokenKey)?.trim();
    if (token == null || token.isEmpty) return null;
    return token;
  }

  @override
  Future<void> saveRefreshToken(String token) async {
    await prefs.setString(AppConstants.refreshTokenKey, token);
  }

  @override
  Future<String?> getRefreshToken() async =>
      prefs.getString(AppConstants.refreshTokenKey)?.trim();

  @override
  Future<void> clearToken() async {
    await prefs.remove(AppConstants.tokenKey);
    await prefs.remove(AppConstants.refreshTokenKey);
  }
}
