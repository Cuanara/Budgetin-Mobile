import 'package:dartz/dartz.dart' show Either;

import '../../../../core/errors/failure.dart';
import '../../../../core/usecase/usecase.dart';
import '../repositories/budget_repository.dart';

class GetBudgetUseCase implements UseCase<BudgetOverview, NoParams> {
  GetBudgetUseCase(this.repository);

  final BudgetRepository repository;

  @override
  Future<Either<Failure, BudgetOverview>> call(NoParams params) =>
      repository.getOverview();
}