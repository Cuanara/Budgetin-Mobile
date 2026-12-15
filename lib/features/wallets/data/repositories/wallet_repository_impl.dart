import 'package:dartz/dartz.dart' show Either;

import '../../../../core/errors/failure.dart';
import '../../../../core/errors/guard.dart';
import '../../domain/entities/wallet.dart';
import '../../domain/repositories/wallet_repository.dart';
import '../datasources/wallet_remote_datasource.dart';

class WalletRepositoryImpl implements WalletRepository {
  WalletRepositoryImpl(this.remote);

  final WalletRemoteDataSource remote;

  @override
  Future<Either<Failure, List<Wallet>>> getWallets() {
    return guardCall(() async {
      final models = await remote.getWallets();
      return models.map((model) => model.toEntity()).toList();
    });
  }

  @override
  Future<Either<Failure, Wallet>> createWallet(String name) {
    return guardCall(() async {
      final model = await remote.createWallet(name);
      return model.toEntity();
    });
  }
}