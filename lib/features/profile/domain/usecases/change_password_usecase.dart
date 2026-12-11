import 'package:dartz/dartz.dart' show Either, Unit;

import '../../../../core/errors/failure.dart';
import '../../../../core/usecase/usecase.dart';
import '../repositories/profile_repository.dart';

class ChangePasswordParams {
  const ChangePasswordParams({
    required this.currentPassword,
    required this.newPassword,
    required this.passwordConfirmation,
  });

  final String currentPassword;
  final String newPassword;
  final String passwordConfirmation;
}

class ChangePasswordUseCase
    implements UseCase<Unit, ChangePasswordParams> {
  ChangePasswordUseCase(this.repository);

  final ProfileRepository repository;

  @override
  Future<Either<Failure, Unit>> call(ChangePasswordParams params) {
    return repository.changePassword(
      currentPassword: params.currentPassword,
      newPassword: params.newPassword,
      passwordConfirmation: params.passwordConfirmation,
    );
  }
}