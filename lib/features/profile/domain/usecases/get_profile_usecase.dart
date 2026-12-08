import 'package:dartz/dartz.dart' show Either;
import '../../../../core/errors/failure.dart';
import '../../../../core/usecase/usecase.dart';
import '../entities/user_profile.dart';
import '../repositories/profile_repository.dart';

class GetProfileUseCase implements UseCase<UserProfile, NoParams> {
  GetProfileUseCase(this.repository);

  final ProfileRepository repository;

  @override
  Future<Either<Failure, UserProfile>> call(NoParams params) =>
      repository.getProfile();
}