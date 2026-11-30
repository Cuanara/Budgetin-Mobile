import 'package:dartz/dartz.dart' show Either;
import '../../../../core/errors/failure.dart';
import '../../../../core/usecase/usecase.dart';
import '../entities/yearly_expense.dart';
import '../repositories/dashboard_repository.dart';

class GetYearlyExpenseUseCase implements UseCase<YearlyExpense, int> {
  GetYearlyExpenseUseCase(this.repository);

  final DashboardRepository repository;

  @override
  Future<Either<Failure, YearlyExpense>> call(int year) =>
      repository.getYearlyExpense(year);
}