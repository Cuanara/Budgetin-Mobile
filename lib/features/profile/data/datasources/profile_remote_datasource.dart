import 'package:budgetin_mobile/core/config/api_endpoint.dart';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/network/dio_error_mapper.dart';
import '../../domain/entities/user_profile.dart';
import '../../presentation/controllers/profile_controller.dart'
    show NotificationSettingsPayload;

abstract class ProfileRemoteDataSource {
  Future<UserProfile> getProfile();

  Future<UserProfile> updateProfile({
    required String userId,
    required String name,
    String? occupation,
    String? phoneNumber,
  });

  Future<UserProfile> patchProfile({
    required String userId,
    String? name,
    String? occupation,
    String? phoneNumber,
    String? avatarFilePath,
  });

  Future<UserProfile> deleteAvatar();

  Future<void> updatePreference(NotificationPreference preference, bool value);

  Future<NotificationSettingsPayload?> getNotificationSettings();

  Future<NotificationSettingsPayload> createNotificationSettings(
    NotificationSettingsPayload payload,
  );

  Future<void> updateNotificationSettings(
    String settingId,
    NotificationSettingsPayload payload,
  );

  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
    required String passwordConfirmation,
  });
}

class ProfileRemoteDataSourceImpl implements ProfileRemoteDataSource {
  ProfileRemoteDataSourceImpl(this._dio);

  final Dio _dio;

  final Map<NotificationPreference, bool> _localPreferences = {
    NotificationPreference.delayEnded: true,
    NotificationPreference.dayBefore: true,
    NotificationPreference.balanceEnough: true,
    NotificationPreference.transactionSuccess: false,
  };

  String? _cachedSettingId;

  /// Akun yang sedang dimuat, supaya pilihan toggle disimpan per akun.
  String _userId = '';

  static const _lastUserKey = 'budgetin.preference.last_user';

  String _preferenceKey(NotificationPreference preference) =>
      'budgetin.preference.$_userId.${preference.name}';

  Future<void> _loadPreferences(dynamic responseData) async {
    final userId = _stringValue(_extractUserMap(responseData), ['id']);
    if (userId != _userId) _cachedSettingId = null;
    _userId = userId;

    final storage = await SharedPreferences.getInstance();
    await storage.setString(_lastUserKey, userId);

    // Belum pernah disimpan: pakai nilai awal.
    for (final preference in _localPreferences.keys.toList()) {
      _localPreferences[preference] =
          preference != NotificationPreference.transactionSuccess;
    }
    await _applySavedPreferences();

    try {
      await getNotificationSettings();
    } catch (error) {
      debugPrint('⚠️ [Profile] GET /settings gagal, pakai simpanan HP: $error');
    }
    debugPrint('⚙️ [Profile] toggle yang dipakai: $_localPreferences');
  }

  /// Pilihan yang disimpan di HP selalu menang atas data server.
  Future<void> _applySavedPreferences() async {
    final storage = await SharedPreferences.getInstance();
    if (_userId.isEmpty) _userId = storage.getString(_lastUserKey) ?? '';

    for (final preference in _localPreferences.keys.toList()) {
      final saved = storage.getBool(_preferenceKey(preference));
      if (saved != null) _localPreferences[preference] = saved;
    }
  }

  Future<void> _savePreferences() async {
    final storage = await SharedPreferences.getInstance();
    for (final entry in _localPreferences.entries) {
      await storage.setBool(_preferenceKey(entry.key), entry.value);
    }
  }

  String _settingsPath({String? id}) {
    final basePath = _dio.options.baseUrl.toLowerCase().endsWith('/api')
        ? '/settings'
        : '/api/settings';
    if (id == null || id.trim().isEmpty) return basePath;
    return '$basePath/${Uri.encodeComponent(id.trim())}';
  }

  @override
  Future<UserProfile> getProfile() async {
    try {
      final response = await _dio.get(ApiEndpoint.me);
      await _loadPreferences(response.data);
      return _mapUserResponse(response.data);
    } on DioException catch (e) {
      throw mapDioException(e);
    }
  }

  @override
  Future<UserProfile> updateProfile({
    required String userId,
    required String name,
    String? occupation,
    String? phoneNumber,
  }) async {
    try {
      final cleanId = userId.trim();
      final body = <String, dynamic>{
        'name': name.trim(),
        if (occupation != null) 'occupation': occupation.trim(),
        if (phoneNumber != null) 'phone_number': phoneNumber.trim(),
      };

      final response = await _dio.put<dynamic>('/users/$cleanId', data: body);

      return _mapUserResponse(response.data, fallbackId: cleanId);
    } on DioException catch (e) {
      throw mapDioException(e);
    }
  }

  @override
  Future<UserProfile> patchProfile({
    required String userId,
    String? name,
    String? occupation,
    String? phoneNumber,
    String? avatarFilePath,
  }) async {
    try {
      final cleanId = userId.trim();
      final hasFile =
          avatarFilePath != null && avatarFilePath.trim().isNotEmpty;

      final dynamic payload = hasFile
          ? FormData.fromMap({
              if (name != null) 'name': name.trim(),
              if (occupation != null) 'occupation': occupation.trim(),
              if (phoneNumber != null) 'phone_number': phoneNumber.trim(),
              'avatar': await MultipartFile.fromFile(avatarFilePath.trim()),
            })
          : <String, dynamic>{
              if (name != null) 'name': name.trim(),
              if (occupation != null) 'occupation': occupation.trim(),
              if (phoneNumber != null) 'phone_number': phoneNumber.trim(),
            };

      final response = await _dio.patch<dynamic>(
        '/users/$cleanId',
        data: payload,
      );

      return _mapUserResponse(response.data, fallbackId: cleanId);
    } on DioException catch (e) {
      throw mapDioException(e);
    }
  }

  @override
  Future<void> updatePreference(
    NotificationPreference preference,
    bool value,
  ) async {
    final previous = _localPreferences[preference] ?? !value;
    _localPreferences[preference] = value;
    await _savePreferences();

    final currentPayload = NotificationSettingsPayload(
      id: _cachedSettingId,
      delayEnded: _localPreferences[NotificationPreference.delayEnded] ?? false,
      dayBefore: _localPreferences[NotificationPreference.dayBefore] ?? false,
      balanceEnough:
          _localPreferences[NotificationPreference.balanceEnough] ?? false,
      transactionSuccess:
          _localPreferences[NotificationPreference.transactionSuccess] ?? false,
    );

    try {
      if (_cachedSettingId != null && _cachedSettingId!.isNotEmpty) {
        await updateNotificationSettings(_cachedSettingId!, currentPayload);
      } else {
        final created = await createNotificationSettings(currentPayload);
        if (created.id != null && created.id!.trim().isNotEmpty) {
          _cachedSettingId = created.id!.trim();
        }
      }
    } catch (_) {
      _localPreferences[preference] = previous;
      await _savePreferences();
      rethrow;
    }

    // Respons server bisa berisi nilai lama, jadi pilihan user dipertahankan.
    debugPrint('⚙️ [Profile] simpan ${preference.name} = $value');
    _localPreferences[preference] = value;
    await _savePreferences();
  }

  @override
  Future<NotificationSettingsPayload?> getNotificationSettings() async {
    try {
      final response = await _dio.get<dynamic>(_settingsPath());
      debugPrint('⚙️ [Profile] GET /settings: ${response.data}');
      final parsed = _parseSettingsResponse(response.data);
      if (parsed == null) return null;

      if (parsed.id != null && parsed.id!.trim().isNotEmpty) {
        _cachedSettingId = parsed.id!.trim();
      }
      _syncLocalPreferences(parsed);
      await _applySavedPreferences();

      return NotificationSettingsPayload(
        id: parsed.id,
        delayEnded:
            _localPreferences[NotificationPreference.delayEnded] ?? false,
        dayBefore: _localPreferences[NotificationPreference.dayBefore] ?? false,
        balanceEnough:
            _localPreferences[NotificationPreference.balanceEnough] ?? false,
        transactionSuccess:
            _localPreferences[NotificationPreference.transactionSuccess] ??
            false,
      );
    } on DioException catch (e) {
      throw mapDioException(e);
    }
  }

  @override
  Future<NotificationSettingsPayload> createNotificationSettings(
    NotificationSettingsPayload payload,
  ) async {
    try {
      final response = await _dio.post<dynamic>(
        _settingsPath(),
        data: payload.toJson(),
      );
      final parsed = _parseSettingsResponse(response.data) ?? payload;
      if (parsed.id != null && parsed.id!.trim().isNotEmpty) {
        _cachedSettingId = parsed.id!.trim();
      }
      _syncLocalPreferences(parsed);
      return parsed;
    } on DioException catch (e) {
      throw mapDioException(e);
    }
  }

  @override
  Future<void> updateNotificationSettings(
    String settingId,
    NotificationSettingsPayload payload,
  ) async {
    try {
      final cleanId = settingId.trim();
      _cachedSettingId = cleanId;
      await _dio.put<dynamic>(
        _settingsPath(id: cleanId),
        data: payload.toJson(),
      );
      _syncLocalPreferences(payload);
    } on DioException catch (e) {
      throw mapDioException(e);
    }
  }

  void _syncLocalPreferences(NotificationSettingsPayload data) {
    _localPreferences[NotificationPreference.delayEnded] = data.delayEnded;
    _localPreferences[NotificationPreference.dayBefore] = data.dayBefore;
    _localPreferences[NotificationPreference.balanceEnough] =
        data.balanceEnough;
    _localPreferences[NotificationPreference.transactionSuccess] =
        data.transactionSuccess;
  }

  NotificationSettingsPayload? _parseSettingsResponse(dynamic rawData) {
    if (rawData == null) return null;

    dynamic current = rawData;
    for (var i = 0; i < 3; i++) {
      if (current is List) {
        if (current.isEmpty) return null;
        current = current.first;
        continue;
      }
      if (current is Map) {
        final map = Map<String, dynamic>.from(current);
        if (map['data'] != null &&
            (map['data'] is Map || map['data'] is List)) {
          current = map['data'];
          continue;
        }
        if (map['setting'] is Map) {
          current = map['setting'];
          continue;
        }
        if (map['settings'] is Map || map['settings'] is List) {
          current = map['settings'];
          continue;
        }
        return _mapSettingsMap(map);
      }
      break;
    }

    return null;
  }

  NotificationSettingsPayload _mapSettingsMap(Map<String, dynamic> map) {
    final id = _nullableString(_firstValue(map, ['id', 'setting_id']));

    final delayEnded = _toBool(
      _firstValue(map, [
        'delay_expired',
        'delayExpired',
        'delay_ended',
        'delayEnded',
      ]),
      fallback: _localPreferences[NotificationPreference.delayEnded] ?? false,
    );

    final dayBefore = _toBool(
      _firstValue(map, [
        'reminder_one_day_before',
        'reminderOneDayBefore',
        'day_before',
        'dayBefore',
      ]),
      fallback: _localPreferences[NotificationPreference.dayBefore] ?? false,
    );

    final balanceEnough = _toBool(
      _firstValue(map, [
        'enough_balance',
        'enoughBalance',
        'balance_enough',
        'balanceEnough',
      ]),
      fallback:
          _localPreferences[NotificationPreference.balanceEnough] ?? false,
    );

    final transactionSuccess = _toBool(
      _firstValue(map, ['transaction_success', 'transactionSuccess']),
      fallback:
          _localPreferences[NotificationPreference.transactionSuccess] ?? false,
    );

    return NotificationSettingsPayload(
      id: id,
      delayEnded: delayEnded,
      dayBefore: dayBefore,
      balanceEnough: balanceEnough,
      transactionSuccess: transactionSuccess,
    );
  }

  bool _toBool(Object? raw, {required bool fallback}) {
    if (raw == null) return fallback;
    if (raw is bool) return raw;
    if (raw is num) return raw != 0;
    final text = raw.toString().trim().toLowerCase();
    if (text == 'true' || text == '1' || text == 'yes') return true;
    if (text == 'false' || text == '0' || text == 'no') return false;
    return fallback;
  }

  @override
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
    required String passwordConfirmation,
  }) async {
    try {
      await _dio.put<dynamic>(
        ApiEndpoint.changePassword,
        data: {
          'current_password': currentPassword,
          'password': newPassword,
          'password_confirmation': passwordConfirmation,
        },
      );
    } on DioException catch (e) {
      throw mapDioException(e);
    }
  }

  @override
  Future<UserProfile> deleteAvatar() async {
    try {
      final response = await _dio.delete<dynamic>(ApiEndpoint.userAvatar);
      return _mapUserResponse(response.data);
    } on DioException catch (e) {
      throw mapDioException(e);
    }
  }

  UserProfile _mapUserResponse(dynamic responseData, {String fallbackId = ''}) {
    final user = _extractUserMap(responseData);

    final joinedValue = _firstValue(user, [
      'joined_at',
      'created_at',
      'joinedAt',
      'createdAt',
    ]);

    final joinedAt = joinedValue == null
        ? null
        : DateTime.tryParse(joinedValue.toString());

    final id = _stringValue(user, ['id']);

    return UserProfile(
      id: id.isNotEmpty ? id : fallbackId,
      name: _stringValue(user, ['name']),
      email: _stringValue(user, ['email']),
      occupation: _nullableString(_firstValue(user, ['occupation', 'job'])),
      phoneNumber: _nullableString(
        _firstValue(user, ['phone_number', 'phoneNumber', 'phone']),
      ),
      joinedAt: joinedAt,
      photoUrl: _resolveAvatarUrl(
        _firstValue(user, [
          'avatar',
          'photo_url',
          'avatar_url',
          'profile_photo_url',
          'photoUrl',
        ]),
      ),
      preferences: Map.of(_localPreferences),
    );
  }

  String? _resolveAvatarUrl(Object? rawValue) {
    final raw = rawValue?.toString().trim();
    if (raw == null || raw.isEmpty) return null;

    var normalized = raw.replaceAll(r'\/', '/');

    // Jika ada URL eksternal yang terselip setelah '/storage/' atau '/storage/https:/'
    final embeddedHttpIndex = normalized.indexOf('http://');
    final embeddedHttpsIndex = normalized.indexOf('https://');
    final embeddedIndex =
        [
          if (embeddedHttpIndex >= 0) embeddedHttpIndex,
          if (embeddedHttpsIndex >= 0) embeddedHttpsIndex,
        ].fold<int?>(
          null,
          (minVal, idx) => minVal == null || idx < minVal ? idx : minVal,
        );

    if (embeddedIndex != null && embeddedIndex > 0) {
      normalized = normalized.substring(embeddedIndex);
    }

    // Perbaiki skema yang terpotong slash-nya (mis. "https:/lh3.googleusercontent.com/...")
    normalized = normalized.replaceFirstMapped(
      RegExp(r'^(https?):/([^/])'),
      (m) => '${m[1]}://${m[2]}',
    );

    final baseUri = Uri.tryParse(_dio.options.baseUrl);
    final origin =
        (baseUri != null && baseUri.hasScheme && baseUri.host.isNotEmpty)
        ? '${baseUri.scheme}://${baseUri.host}${baseUri.hasPort ? ':${baseUri.port}' : ''}'
        : '';

    if (normalized.startsWith('http://') || normalized.startsWith('https://')) {
      final uri = Uri.tryParse(normalized);
      if (uri != null &&
          origin.isNotEmpty &&
          uri.host == Uri.tryParse(origin)?.host &&
          uri.path.startsWith('/storage/')) {
        return '$origin${uri.path}';
      }
      return normalized;
    }

    if (origin.isEmpty) return normalized;

    final cleanPath = normalized.startsWith('/')
        ? (normalized.startsWith('/storage/')
              ? normalized
              : '/storage$normalized')
        : (normalized.startsWith('storage/')
              ? '/$normalized'
              : '/storage/$normalized');

    return '$origin$cleanPath';
  }

  Map<String, dynamic> _extractUserMap(dynamic responseData) {
    dynamic current = responseData;

    for (var i = 0; i < 3; i++) {
      if (current is! Map) break;

      final map = Map<String, dynamic>.from(current);

      if (map['data'] is Map) {
        current = map['data'];
        continue;
      }

      if (map['user'] is Map) {
        current = map['user'];
        continue;
      }

      return map;
    }

    throw const FormatException(
      'Format respons GET /me tidak berisi data user.',
    );
  }

  Object? _firstValue(Map<String, dynamic> map, List<String> keys) {
    for (final key in keys) {
      final value = map[key];
      if (value != null) return value;
    }
    return null;
  }

  String _stringValue(Map<String, dynamic> map, List<String> keys) {
    return _firstValue(map, keys)?.toString() ?? '';
  }

  String? _nullableString(Object? value) {
    final text = value?.toString().trim();
    if (text == null || text.isEmpty) return null;
    return text;
  }
}