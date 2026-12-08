import 'package:dartz/dartz.dart' show Either, Unit, unit;
import '../../../../core/errors/failure.dart';
import '../../../../core/errors/guard.dart';
import '../../domain/entities/user_profile.dart';
import '../../domain/repositories/profile_repository.dart';
import '../datasources/profile_remote_datasource.dart';

class ProfileRepositoryImpl implements ProfileRepository {
  ProfileRepositoryImpl(this.remote);

  final ProfileRemoteDataSource remote;

  @override
  Future<Either<Failure, UserProfile>> getProfile() {
    return guardCall(() => remote.getProfile());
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
}