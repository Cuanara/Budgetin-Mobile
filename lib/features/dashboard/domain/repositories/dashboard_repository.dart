import 'package:dartz/dartz.dart' show Either, Unit;
import '../../../../core/errors/failure.dart';
import '../entities/dashboard_summary.dart';
import '../entities/recent_transaction.dart';
import '../entities/transaction_input.dart';
import '../entities/yearly_expense.dart';

abstract class DashboardRepository {
  Future<Either<Failure, DashboardSummary>> getSummary();
  Future<Either<Failure, YearlyExpense>> getYearlyExpense(int year);
  Future<Either<Failure, List<RecentTransaction>>> getRecentTransactions({
    int limit = 3,
  });
  Future<Either<Failure, Unit>> saveTransaction(TransactionInput input);
}