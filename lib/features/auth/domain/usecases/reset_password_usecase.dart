import 'package:dartz/dartz.dart' show Either, Unit;

import '../../../../core/errors/failure.dart';
import '../../../../core/usecase/usecase.dart';
import '../repositories/auth_repository.dart';

class ResetPasswordParams {
  const ResetPasswordParams({
    required this.email,
    required this.otp,
    required this.password,
    required this.passwordConfirmation,
  });

  final String email;
  final String otp;
  final String password;
  final String passwordConfirmation;
}

class ResetPasswordUseCase
    implements UseCase<Unit, ResetPasswordParams> {
  ResetPasswordUseCase(this.repository);

  final AuthRepository repository;

  @override
  Future<Either<Failure, Unit>> call(ResetPasswordParams params) {
    return repository.resetPassword(
      email: params.email,
      otp: params.otp,
      password: params.password,
      passwordConfirmation: params.passwordConfirmation,
    );
  }
}