import 'package:dartz/dartz.dart' show Either, Unit;

import '../../../../core/errors/failure.dart';
import '../../../../core/usecase/usecase.dart';
import '../repositories/auth_repository.dart';

class VerifyOtpParams {
  const VerifyOtpParams({required this.email, required this.otp});

  final String email;
  final String otp;
}

class VerifyOtpUseCase implements UseCase<Unit, VerifyOtpParams> {
  VerifyOtpUseCase(this.repository);

  final AuthRepository repository;

  @override
  Future<Either<Failure, Unit>> call(VerifyOtpParams p) =>
      repository.verifyOtp(email: p.email, otp: p.otp);
}