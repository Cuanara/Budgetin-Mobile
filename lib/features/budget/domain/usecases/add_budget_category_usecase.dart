import 'package:dartz/dartz.dart' show Either, Unit;

import '../../../../core/errors/failure.dart';
import '../../../../core/usecase/usecase.dart';
import '../entities/add_category_input.dart';
import '../repositories/budget_repository.dart';

class AddBudgetCategoryUseCase implements UseCase<Unit, AddCategoryInput> {
  AddBudgetCategoryUseCase(this.repository);

  final BudgetRepository repository;

  @override
  Future<Either<Failure, Unit>> call(AddCategoryInput input) =>
      repository.addCategory(input);
}