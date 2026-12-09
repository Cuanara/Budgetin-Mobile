import 'package:dartz/dartz.dart' show Either;

import '../../../../core/errors/failure.dart';
import '../../../../core/usecase/usecase.dart';
import '../entities/history_transaction.dart';
import '../repositories/history_repository.dart';

class GetHistoryUseCase implements UseCase<List<HistoryTransaction>, NoParams> {
  GetHistoryUseCase(this.repository);

  final HistoryRepository repository;

  @override
  Future<Either<Failure, List<HistoryTransaction>>> call(NoParams params) =>
      repository.getAll();
}