import 'package:dartz/dartz.dart' show Either, Unit;

import '../../../../core/errors/failure.dart';
import '../../../../core/usecase/usecase.dart';
import '../repositories/savings_repository.dart';

class DepositParams {
  const DepositParams(this.targetId, this.amount);

  final String targetId;
  final int amount;
}

class DepositSavingsUseCase implements UseCase<Unit, DepositParams> {
  DepositSavingsUseCase(this.repository);

  final SavingsRepository repository;

  @override
  Future<Either<Failure, Unit>> call(DepositParams p) =>
      repository.deposit(p.targetId, p.amount);
}