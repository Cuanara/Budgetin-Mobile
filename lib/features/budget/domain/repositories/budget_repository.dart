import 'package:dartz/dartz.dart' show Either, Unit;

import '../../../../core/errors/failure.dart';
import '../entities/add_category_input.dart';
import '../entities/budget_category.dart';

class BudgetOverview {
  const BudgetOverview({required this.income, required this.categories});

  final int income;
  final List<BudgetCategory> categories;
}

abstract class BudgetRepository {
  Future<Either<Failure, BudgetOverview>> getOverview();
  Future<Either<Failure, Unit>> updateIncome(int income);
  Future<Either<Failure, Unit>> addCategory(AddCategoryInput input);
  Future<Either<Failure, Unit>> deleteCategory(String id);
}