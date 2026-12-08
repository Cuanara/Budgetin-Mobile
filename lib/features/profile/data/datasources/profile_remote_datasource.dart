import 'package:dio/dio.dart';

import '../../../../core/config/api_endpoint.dart';
import '../../../../core/network/dio_error_mapper.dart';
import '../../domain/entities/user_profile.dart';

abstract class ProfileRemoteDataSource {
  Future<UserProfile> getProfile();

  Future<void> updatePreference(
    NotificationPreference preference,
    bool value,
  );
}

class ProfileRemoteDataSourceImpl implements ProfileRemoteDataSource {
  ProfileRemoteDataSourceImpl(this._dio);

  final Dio _dio;

  // Preferensi masih lokal karena belum ada endpoint backend-nya.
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
      final user = _extractUserMap(response.data);

      final joinedValue = _firstValue(
        user,
        ['joined_at', 'created_at', 'joinedAt', 'createdAt'],
      );
      final joinedAt = joinedValue == null
          ? null
          : DateTime.tryParse(joinedValue.toString());

      return UserProfile(
        id: _stringValue(user, ['id']),
        name: _stringValue(user, ['name']),
        email: _stringValue(user, ['email']),
        occupation: _nullableString(
          _firstValue(user, ['occupation', 'job']),
        ),
        joinedAt: joinedAt,
        photoUrl: _nullableString(
          _firstValue(user, [
            'photo_url',
            'avatar_url',
            'profile_photo_url',
            'photoUrl',
          ]),
        ),
        preferences: Map.of(_localPreferences),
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
    // Lokal saja sampai endpoint preferensi tersedia di backend.
    _localPreferences[preference] = value;
  }

  Map<String, dynamic> _extractUserMap(dynamic responseData) {
    dynamic current = responseData;

    // Mendukung bentuk respons seperti:
    // { "data": { "id": ..., "name": ... } }
    // { "data": { "user": { "id": ..., "name": ... } } }
    for (var i = 0; i < 3; i++) {
      if (current is! Map) {
        break;
      }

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

  Object? _firstValue(
    Map<String, dynamic> map,
    List<String> keys,
  ) {
    for (final key in keys) {
      final value = map[key];
      if (value != null) return value;
    }
    return null;
  }

  String _stringValue(
    Map<String, dynamic> map,
    List<String> keys,
  ) {
    return _firstValue(map, keys)?.toString() ?? '';
  }

  String? _nullableString(Object? value) {
    final text = value?.toString().trim();
    if (text == null || text.isEmpty) return null;
    return text;
  }
}