import 'package:dartz/dartz.dart' show Either, Unit;

import '../../../../core/errors/failure.dart';
import '../../../../core/usecase/usecase.dart';
import '../repositories/auth_repository.dart';

class LoginGoogleParams {
  const LoginGoogleParams({required this.idToken, this.remember = true});

  final String idToken;
  final bool remember;
}

class LoginGoogleUseCase implements UseCase<Unit, LoginGoogleParams> {
  LoginGoogleUseCase(this.repository);

  final AuthRepository repository;

  @override
  Future<Either<Failure, Unit>> call(LoginGoogleParams p) =>
      repository.loginGoogle(idToken: p.idToken, remember: p.remember);
}