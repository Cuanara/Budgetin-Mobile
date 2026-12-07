import 'package:dartz/dartz.dart' show Either, Unit;

import '../../../../core/errors/failure.dart';
import '../../../../core/usecase/usecase.dart';
import '../repositories/history_repository.dart';

class DeleteHistoryUseCase implements UseCase<Unit, String> {
  DeleteHistoryUseCase(this.repository);

  final HistoryRepository repository;

  @override
  Future<Either<Failure, Unit>> call(String id) => repository.delete(id);
}