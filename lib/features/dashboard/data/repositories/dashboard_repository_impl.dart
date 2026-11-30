import 'package:dartz/dartz.dart' show Either, Unit, unit;
import '../../../../core/errors/failure.dart';
import '../../../../core/errors/guard.dart';
import '../../domain/entities/dashboard_summary.dart';
import '../../domain/entities/recent_transaction.dart';
import '../../domain/entities/transaction_input.dart';
import '../../domain/entities/yearly_expense.dart';
import '../../domain/repositories/dashboard_repository.dart';
import '../datasources/dashboard_remote_datasource.dart';
import '../datasources/transaction_remote_datasource.dart';

class DashboardRepositoryImpl implements DashboardRepository {
  DashboardRepositoryImpl({
    required this.dashboardRemote,
    required this.transactionRemote,
  });

  final DashboardRemoteDataSource dashboardRemote; // data contoh
  final TransactionRemoteDataSource transactionRemote; // API asli

  @override
  Future<Either<Failure, DashboardSummary>> getSummary() {
    return guardCall(() async => (await dashboardRemote.getSummary()).toEntity());
  }

  @override
  Future<Either<Failure, YearlyExpense>> getYearlyExpense(int year) {
    return guardCall(
      () async => (await dashboardRemote.getYearlyExpense(year)).toEntity(),
    );
  }

  @override
  Future<Either<Failure, List<RecentTransaction>>> getRecentTransactions({
    int limit = 3,
  }) {
    return guardCall(() async {
      final items = await transactionRemote.getRecent(limit: limit);
      return items.map((e) => e.toEntity()).toList();
    });
  }

  @override
  Future<Either<Failure, Unit>> saveTransaction(TransactionInput input) {
    return guardCall(() async {
      await transactionRemote.create(input); // simpan ke backend (asli)
      await dashboardRemote.saveTransaction(input); // hanya untuk angka contoh
      return unit;
    });
  }
}