import 'package:dartz/dartz.dart' show Either, Unit;

import '../../../../core/errors/failure.dart';
import '../../../../core/usecase/usecase.dart';
import '../entities/transaction_input.dart';
import '../repositories/transaction_repository.dart';

class SaveTransactionUseCase implements UseCase<Unit, TransactionInput> {
  SaveTransactionUseCase(this.repository);

  final TransactionRepository repository;

  @override
  Future<Either<Failure, Unit>> call(TransactionInput input) =>
      repository.create(input);
}