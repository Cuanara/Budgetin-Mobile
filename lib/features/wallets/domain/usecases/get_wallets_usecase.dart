import 'package:dartz/dartz.dart';

import '../../../../core/errors/failure.dart';
import '../entities/wallet.dart';
import '../repositories/wallet_repository.dart';

class GetWalletsUseCase {
  GetWalletsUseCase(this.repository);

  final WalletRepository repository;

  Future<Either<Failure, List<Wallet>>> call() {
    return repository.getWallets();
  }
}