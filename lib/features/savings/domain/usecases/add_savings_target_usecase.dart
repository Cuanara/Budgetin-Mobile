import 'package:dartz/dartz.dart' show Either;

import '../../../../core/errors/failure.dart';
import '../repositories/savings_repository.dart';

class AddSavingsTargetUseCase {
  AddSavingsTargetUseCase(this._repository);

  final SavingsRepository _repository;

  Future<Either<Failure, String>> call(AddTargetParams params) {
    return _repository.addTarget(
      params.name,
      params.target,
      targetDate: params.targetDate,
    );
  }
}

class AddTargetParams {
  const AddTargetParams(
    this.name,
    this.target, {
    this.targetDate,
  });

  final String name;
  final int? target;
  final DateTime? targetDate;
}