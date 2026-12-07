import 'package:dartz/dartz.dart' show Either;

import '../../../../core/errors/failure.dart';
import '../../../../core/usecase/usecase.dart';
import '../entities/savings_overview.dart';
import '../repositories/savings_repository.dart';

class GetSavingsUseCase implements UseCase<SavingsOverview, NoParams> {
  GetSavingsUseCase(this.repository);

  final SavingsRepository repository;

  @override
  Future<Either<Failure, SavingsOverview>> call(NoParams params) =>
      repository.getOverview();
}