import 'package:dartz/dartz.dart' show Either, Unit;

import '../../../../core/errors/failure.dart';
import '../../../../core/usecase/usecase.dart';
import '../repositories/auth_repository.dart';

class ForgotPasswordParams {
  const ForgotPasswordParams({required this.email});

  final String email;
}

class ForgotPasswordUseCase
    implements UseCase<Unit, ForgotPasswordParams> {
  ForgotPasswordUseCase(this.repository);

  final AuthRepository repository;

  @override
  Future<Either<Failure, Unit>> call(ForgotPasswordParams params) {
    return repository.forgotPassword(email: params.email);
  }
}