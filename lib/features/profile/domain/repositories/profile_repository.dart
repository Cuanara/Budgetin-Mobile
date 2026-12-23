import 'package:dartz/dartz.dart' show Either, Unit;

import '../../../../core/errors/failure.dart';
import '../../presentation/controllers/profile_controller.dart'
show NotificationSettingsPayload;
import '../entities/user_profile.dart';

abstract class ProfileRepository {
  Future<Either<Failure, UserProfile>> getProfile();

  Future<Either<Failure, UserProfile>> updateProfile({
    required String userId,
    required String name,
    String? occupation,
    String? phoneNumber,
  });

  Future<Either<Failure, UserProfile>> patchProfile({
    required String userId,
    String? name,
    String? occupation,
    String? phoneNumber,
    String? avatarFilePath,
  });

  Future<Either<Failure, Unit>> updatePreference(
    NotificationPreference preference,
    bool value,
  );

  /// Mengambil pengaturan notifikasi milik user login (`GET /api/settings`).
  Future<Either<Failure, NotificationSettingsPayload?>>
      getNotificationSettings();

  /// Membuat pengaturan notifikasi awal (`POST /api/settings`).
  Future<Either<Failure, NotificationSettingsPayload>>
      createNotificationSettings(NotificationSettingsPayload payload);

  /// Mengubah pengaturan notifikasi (`PUT /api/settings/{id}`).
  Future<Either<Failure, Unit>> updateNotificationSettings(
    String settingId,
    NotificationSettingsPayload payload,
  );

  Future<Either<Failure, Unit>> changePassword({
    required String currentPassword,
    required String newPassword,
    required String passwordConfirmation,
  });

  Future<Either<Failure, UserProfile>> deleteAvatar();
}