import 'package:dartz/dartz.dart' show Either, Unit;

import '../../../../core/errors/failure.dart';
import '../../../../core/usecase/usecase.dart';
import '../entities/user_profile.dart';
import '../repositories/profile_repository.dart';

class PreferenceChange {
  const PreferenceChange(this.preference, this.value);

  final NotificationPreference preference;
  final bool value;
}

class UpdateNotificationPreferenceUseCase
    implements UseCase<Unit, PreferenceChange> {
  UpdateNotificationPreferenceUseCase(this.repository);

  final ProfileRepository repository;

  @override
  Future<Either<Failure, Unit>> call(PreferenceChange change) =>
      repository.updatePreference(change.preference, change.value);
}