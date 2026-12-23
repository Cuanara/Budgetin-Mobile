import 'package:dartz/dartz.dart' show Either, Unit, unit;

import '../../../../core/errors/failure.dart';
import '../../../../core/errors/guard.dart';
import '../../domain/entities/user_profile.dart';
import '../../domain/repositories/profile_repository.dart';
import '../../presentation/controllers/profile_controller.dart'
    show NotificationSettingsPayload;
import '../datasources/profile_remote_datasource.dart';

class ProfileRepositoryImpl implements ProfileRepository {
  ProfileRepositoryImpl(this.remote);

  final ProfileRemoteDataSource remote;

  @override
  Future<Either<Failure, UserProfile>> getProfile() {
    return guardCall(() => remote.getProfile());
  }

  @override
  Future<Either<Failure, UserProfile>> updateProfile({
    required String userId,
    required String name,
    String? occupation,
    String? phoneNumber,
  }) {
    return guardCall(
      () => remote.updateProfile(
        userId: userId,
        name: name,
        occupation: occupation,
        phoneNumber: phoneNumber,
      ),
    );
  }

  @override
  Future<Either<Failure, UserProfile>> patchProfile({
    required String userId,
    String? name,
    String? occupation,
    String? phoneNumber,
    String? avatarFilePath,
  }) {
    return guardCall(
      () => remote.patchProfile(
        userId: userId,
        name: name,
        occupation: occupation,
        phoneNumber: phoneNumber,
        avatarFilePath: avatarFilePath,
      ),
    );
  }

  @override
  Future<Either<Failure, Unit>> updatePreference(
    NotificationPreference preference,
    bool value,
  ) {
    return guardCall(() async {
      await remote.updatePreference(preference, value);
      return unit;
    });
  }

  @override
  Future<Either<Failure, NotificationSettingsPayload?>>
      getNotificationSettings() {
    return guardCall(() => remote.getNotificationSettings());
  }

  @override
  Future<Either<Failure, NotificationSettingsPayload>>
      createNotificationSettings(NotificationSettingsPayload payload) {
    return guardCall(() => remote.createNotificationSettings(payload));
  }

  @override
  Future<Either<Failure, Unit>> updateNotificationSettings(
    String settingId,
    NotificationSettingsPayload payload,
  ) {
    return guardCall(() async {
      await remote.updateNotificationSettings(settingId, payload);
      return unit;
    });
  }

  @override
  Future<Either<Failure, Unit>> changePassword({
    required String currentPassword,
    required String newPassword,
    required String passwordConfirmation,
  }) {
    return guardCall(() async {
      await remote.changePassword(
        currentPassword: currentPassword,
        newPassword: newPassword,
        passwordConfirmation: passwordConfirmation,
      );
      return unit;
    });
  }

  @override
  Future<Either<Failure, UserProfile>> deleteAvatar() {
    return guardCall(() => remote.deleteAvatar());
  }
}