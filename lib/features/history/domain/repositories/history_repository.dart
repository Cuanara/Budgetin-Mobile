import 'package:dartz/dartz.dart' show Either, Unit;

import '../../../../core/errors/failure.dart';
import '../entities/history_transaction.dart';

abstract class HistoryRepository {
  Future<Either<Failure, List<HistoryTransaction>>> getAll();
  Future<Either<Failure, Unit>> delete(String id);
}