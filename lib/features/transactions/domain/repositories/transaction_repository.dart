import 'package:dartz/dartz.dart' show Either, Unit;

import '../../../../core/errors/failure.dart';
import '../entities/recent_transaction.dart';
import '../entities/transaction_form_options.dart';
import '../entities/transaction_input.dart';

abstract class TransactionRepository {
  Future<Either<Failure, List<RecentTransaction>>> getRecent({int limit = 3});
  Future<Either<Failure, Unit>> create(TransactionInput input);

  /// Wallet, tujuan tabungan, dan kategori untuk form tambah transaksi.
  Future<Either<Failure, TransactionFormOptions>> getFormOptions();
}