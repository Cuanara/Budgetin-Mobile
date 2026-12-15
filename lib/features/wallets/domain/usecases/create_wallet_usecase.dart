import 'package:dartz/dartz.dart';

import '../../../../core/errors/failure.dart';
import '../entities/wallet.dart';
import '../repositories/wallet_repository.dart';

class CreateWalletUseCase {
  CreateWalletUseCase(this.repository);

  final WalletRepository repository;

  Future<Either<Failure, Wallet>> call(String name) {
    return repository.createWallet(name);
  }
}