import 'package:dartz/dartz.dart' show Either, Unit;

import '../../../../core/errors/failure.dart';
import '../entities/recent_transaction.dart';
import '../entities/transaction_input.dart';

abstract class TransactionRepository {
  Future<Either<Failure, List<RecentTransaction>>> getRecent({int limit = 3});
  Future<Either<Failure, Unit>> create(TransactionInput input);
}