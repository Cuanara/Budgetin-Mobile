import 'package:dartz/dartz.dart' show Either;

import '../../../../core/errors/failure.dart';
import '../../../../core/usecase/usecase.dart';
import '../repositories/savings_repository.dart';

class AddTargetParams {
  const AddTargetParams(this.name, this.target);

  final String name;
  final int? target;
}

class AddSavingsTargetUseCase implements UseCase<String, AddTargetParams> {
  AddSavingsTargetUseCase(this.repository);

  final SavingsRepository repository;

  @override
  Future<Either<Failure, String>> call(AddTargetParams p) =>
      repository.addTarget(p.name, p.target);
}