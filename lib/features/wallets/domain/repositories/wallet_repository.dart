import 'package:dartz/dartz.dart' show Either;

import '../../../../core/errors/failure.dart';
import '../entities/wallet.dart';

abstract class WalletRepository {
  Future<Either<Failure, List<Wallet>>> getWallets();

  Future<Either<Failure, Wallet>> createWallet(String name);
}