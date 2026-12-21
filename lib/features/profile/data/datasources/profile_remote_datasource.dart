import 'package:dio/dio.dart';

import '../../../../core/config/api_endpoint.dart';
import '../../../../core/network/dio_error_mapper.dart';
import '../../domain/entities/user_profile.dart';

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

  @override
  Future<UserProfile> getProfile() async {
    try {
      final response = await _dio.get(ApiEndpoint.me);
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

      final response = await _dio.put<dynamic>(
        '/users/$cleanId',
        data: body,
      );

      return _mapUserResponse(
        response.data,
        fallbackId: cleanId,
      );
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

      return _mapUserResponse(
        response.data,
        fallbackId: cleanId,
      );
    } on DioException catch (e) {
      throw mapDioException(e);
    }
  }

  @override
  Future<void> updatePreference(
    NotificationPreference preference,
    bool value,
  ) async {
    // Preferensi masih lokal karena endpoint-nya belum tersedia.
    _localPreferences[preference] = value;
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
      final response = await _dio.delete<dynamic>('/users/avatar');
      return _mapUserResponse(response.data);
    } on DioException catch (e) {
      throw mapDioException(e);
    }
  }

  UserProfile _mapUserResponse(
    dynamic responseData, {
    String fallbackId = '',
  }) {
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

    final normalized = raw.replaceAll(r'\/', '/');

    if (normalized.startsWith('http://') || normalized.startsWith('https://')) {
      return normalized;
    }

    final baseUri = Uri.tryParse(_dio.options.baseUrl);
    final origin =
        (baseUri != null && baseUri.hasScheme && baseUri.host.isNotEmpty)
            ? '${baseUri.scheme}://${baseUri.host}${baseUri.hasPort ? ':${baseUri.port}' : ''}'
            : '';

    if (origin.isEmpty) return normalized;

    final cleanPath =
        normalized.startsWith('/') ? normalized : '/storage/$normalized';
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