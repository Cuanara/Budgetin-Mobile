import 'package:dartz/dartz.dart' show Either;
import '../../../../core/errors/failure.dart';
import '../../../../core/usecase/usecase.dart';
import '../entities/dashboard_summary.dart';
import '../repositories/dashboard_repository.dart';

class GetDashboardSummaryUseCase
    implements UseCase<DashboardSummary, NoParams> {
  GetDashboardSummaryUseCase(this.repository);

  final DashboardRepository repository;

  @override
  Future<Either<Failure, DashboardSummary>> call(NoParams params) =>
      repository.getSummary();
}