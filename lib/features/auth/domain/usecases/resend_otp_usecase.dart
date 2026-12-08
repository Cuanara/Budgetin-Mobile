import 'package:dartz/dartz.dart' show Either, Unit;

import '../../../../core/errors/failure.dart';
import '../../../../core/usecase/usecase.dart';
import '../repositories/auth_repository.dart';

class ResendOtpUseCase implements UseCase<Unit, String> {
  ResendOtpUseCase(this.repository);

  final AuthRepository repository;

  @override
  Future<Either<Failure, Unit>> call(String email) =>
      repository.resendOtp(email: email);
}