import 'package:dartz/dartz.dart' show Either, Unit;

import '../../../../core/errors/failure.dart';
import '../../../../core/usecase/usecase.dart';
import '../repositories/budget_repository.dart';

class DeleteBudgetCategoryUseCase implements UseCase<Unit, String> {
  DeleteBudgetCategoryUseCase(this.repository);

  final BudgetRepository repository;

  @override
  Future<Either<Failure, Unit>> call(String id) =>
      repository.deleteCategory(id);
}