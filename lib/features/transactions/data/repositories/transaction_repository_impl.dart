import 'package:dartz/dartz.dart' show Either, Unit, unit;

import '../../../../core/errors/failure.dart';
import '../../../../core/errors/guard.dart';
import '../../domain/entities/recent_transaction.dart';
import '../../domain/entities/transaction_form_options.dart';
import '../../domain/entities/transaction_input.dart';
import '../../domain/repositories/transaction_repository.dart';
import '../datasources/transaction_remote_datasource.dart';

class TransactionRepositoryImpl implements TransactionRepository {
  TransactionRepositoryImpl(this.remote);

  final TransactionRemoteDataSource remote;

  @override
  Future<Either<Failure, List<RecentTransaction>>> getRecent({int limit = 3}) {
    return guardCall(() async {
      final models = await remote.getRecent(limit: limit);
      return models.map((m) => m.toEntity()).toList();
    });
  }

  @override
  Future<Either<Failure, Unit>> create(TransactionInput input) {
    return guardCall(() async {
      await remote.create(input);
      return unit;
    });
  }

  @override
  Future<Either<Failure, TransactionFormOptions>> getFormOptions() {
    return guardCall(() => remote.getFormOptions());
  }
}