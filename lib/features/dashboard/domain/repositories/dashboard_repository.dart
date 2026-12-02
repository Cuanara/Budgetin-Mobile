import 'package:dartz/dartz.dart' show Either;

import '../../../../core/errors/failure.dart';
import '../entities/dashboard_summary.dart';
import '../entities/yearly_expense.dart';

abstract class DashboardRepository {
  Future<Either<Failure, DashboardSummary>> getSummary();
  Future<Either<Failure, YearlyExpense>> getYearlyExpense(int year);
}