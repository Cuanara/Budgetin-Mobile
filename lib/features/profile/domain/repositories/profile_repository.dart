import 'package:dartz/dartz.dart' show Either, Unit;

import '../../../../core/errors/failure.dart';
import '../entities/user_profile.dart';

abstract class ProfileRepository {
  Future<Either<Failure, UserProfile>> getProfile();

  Future<Either<Failure, Unit>> updatePreference(
    NotificationPreference preference,
    bool value,
  );

  Future<Either<Failure, Unit>> changePassword({
    required String currentPassword,
    required String newPassword,
    required String passwordConfirmation,
  });
}