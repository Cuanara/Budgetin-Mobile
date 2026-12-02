import 'package:dartz/dartz.dart' show Either, Unit;

import '../../../../core/errors/failure.dart';
import '../../../../core/usecase/usecase.dart';
import '../repositories/budget_repository.dart';

class UpdateIncomeUseCase implements UseCase<Unit, int> {
  UpdateIncomeUseCase(this.repository);

  final BudgetRepository repository;

  @override
  Future<Either<Failure, Unit>> call(int income) =>
      repository.updateIncome(income);
}