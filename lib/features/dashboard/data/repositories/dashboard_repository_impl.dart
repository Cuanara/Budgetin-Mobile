import 'package:dartz/dartz.dart' show Either;

import '../../../../core/errors/failure.dart';
import '../../../../core/errors/guard.dart';
import '../../domain/entities/dashboard_summary.dart';
import '../../domain/entities/yearly_expense.dart';
import '../../domain/repositories/dashboard_repository.dart';
import '../datasources/dashboard_remote_datasource.dart';

class DashboardRepositoryImpl implements DashboardRepository {
  DashboardRepositoryImpl({required this.dashboardRemote});

  final DashboardRemoteDataSource dashboardRemote; // data contoh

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
}