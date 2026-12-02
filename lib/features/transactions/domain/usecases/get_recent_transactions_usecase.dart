import 'package:dartz/dartz.dart' show Either;

import '../../../../core/errors/failure.dart';
import '../../../../core/usecase/usecase.dart';
import '../entities/recent_transaction.dart';
import '../repositories/transaction_repository.dart';

class GetRecentTransactionsUseCase
    implements UseCase<List<RecentTransaction>, NoParams> {
  GetRecentTransactionsUseCase(this.repository);

  final TransactionRepository repository;

  @override
  Future<Either<Failure, List<RecentTransaction>>> call(NoParams params) =>
      repository.getRecent();
}