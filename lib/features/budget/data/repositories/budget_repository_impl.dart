import 'package:budgetin_mobile/features/budget/domain/entities/category_option.dart';
import 'package:dartz/dartz.dart' show Either, Unit, unit;

import '../../../../core/errors/failure.dart';
import '../../../../core/errors/guard.dart';
import '../../domain/entities/add_category_input.dart';
import '../../domain/entities/rollover.dart';
import '../../domain/repositories/budget_repository.dart';
import '../datasources/budget_remote_datasource.dart';

class BudgetRepositoryImpl implements BudgetRepository {
  BudgetRepositoryImpl(this.remote);

  final BudgetRemoteDataSource remote;

  @override
  Future<Either<Failure, BudgetOverview>> getOverview() {
    return guardCall(() async => (await remote.getOverview()).toEntity());
  }

  @override
  Future<Either<Failure, Unit>> updateIncome(int income) {
    return guardCall(() async {
      await remote.updateIncome(income);
      return unit;
    });
  }

  @override
  Future<Either<Failure, Unit>> addCategory(AddCategoryInput input) {
    return guardCall(() async {
      await remote.addCategory(input);
      return unit;
    });
  }

  @override
  Future<Either<Failure, Unit>> deleteCategory(String id) {
    return guardCall(() async {
      await remote.deleteCategory(id);
      return unit;
    });
  }

  @override
  Future<Either<Failure, List<CategoryOption>>> getCategoryOptions() {
    return guardCall(() => remote.getCategoryOptions());
  }

  @override
  Future<Either<Failure, RolloverCheck>> checkRollover() {
    return guardCall(() => remote.checkRollover());
  }

  @override
  Future<Either<Failure, Unit>> rollover(RolloverRequest request) {
    return guardCall(() async {
      await remote.rollover(request);
      return unit;
    });
  }

  @override
  Future<Either<Failure, List<RolloverHistoryItem>>> getRolloverHistory() {
    return guardCall(() => remote.getRolloverHistory());
  }
}