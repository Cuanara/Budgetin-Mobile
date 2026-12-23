import 'package:budgetin_mobile/features/auth/data/datasources/auth_local_datasource.dart';
import 'package:budgetin_mobile/features/auth/data/datasources/auth_remote_datasource.dart';
import 'package:dartz/dartz.dart' show Either, Right, Unit, unit;

import '../../../../core/errors/failure.dart';
import '../../../../core/errors/guard.dart';
import '../../../../core/network/dio_client.dart';
import '../../domain/repositories/auth_repository.dart';

class AuthRepositoryImpl implements AuthRepository {
  AuthRepositoryImpl({
    required this.remote,
    required this.local,
    required this.dioClient,
  });

  final AuthRemoteDataSource remote;
  final AuthLocalDataSource local;
  final DioClient dioClient;

  Future<void> _saveSession(String token) async {
    final cleanToken = token.trim();
    dioClient.setToken(cleanToken);
    await local.saveToken(cleanToken);
  }

  @override
  Future<Either<Failure, Unit>> login({
    required String email,
    required String password,
    required bool remember,
  }) {
    return guardCall(() async {
      final response = await remote.login(email, password, remember: remember);
      await _saveSession(response.accessToken);
      return unit;
    });
  }

  @override
  Future<Either<Failure, Unit>> loginGoogle({
    required String idToken,
    required bool remember,
  }) {
    return guardCall(() async {
      final response = await remote.loginGoogle(idToken, remember: remember);
      await _saveSession(response.accessToken);
      return unit;
    });
  }

  @override
  Future<Either<Failure, Unit>> register({
    required String name,
    required String email,
    required String password,
  }) {
    return guardCall(() async {
      await remote.register(name, email, password);
      return unit;
    });
  }

  @override
  Future<Either<Failure, Unit>> verifyOtp({
    required String email,
    required String otp,
  }) {
    return guardCall(() async {
      await remote.verifyOtp(email, otp);
      return unit;
    });
  }

  @override
  Future<Either<Failure, Unit>> resendOtp({required String email}) {
    return guardCall(() async {
      await remote.resendOtp(email);
      return unit;
    });
  }

  @override
  Future<Either<Failure, Unit>> forgotPassword({required String email}) {
    return guardCall(() async {
      await remote.forgotPassword(email);
      return unit;
    });
  }

  @override
  Future<Either<Failure, Unit>> resetPassword({
    required String email,
    required String otp,
    required String password,
    required String passwordConfirmation,
  }) {
    return guardCall(() async {
      await remote.resetPassword(
        email: email,
        otp: otp,
        password: password,
        passwordConfirmation: passwordConfirmation,
      );
      return unit;
    });
  }

  @override
  Future<Either<Failure, String>> refreshToken() {
    return guardCall(() async {
      final response = await remote.refreshToken();
      final newToken = response.accessToken.trim();
      if (newToken.isEmpty) {
        throw const FormatException('Access token hasil refresh kosong.');
      }
      await _saveSession(newToken);
      return newToken;
    });
  }

  @override
  Future<Either<Failure, Unit>> logout() async {
    try {
      await remote.logout();
    } catch (_) {
      // Tetap hapus sesi lokal meskipun endpoint logout gagal.
    }

    await local.clearToken();
    dioClient.setToken(null);

    return const Right(unit);
  }
}