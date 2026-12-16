import 'package:dartz/dartz.dart' show Either, Unit;

import '../../../../core/errors/failure.dart';
import '../entities/savings_overview.dart';

abstract class SavingsRepository {
  Future<Either<Failure, SavingsOverview>> getOverview();

  Future<Either<Failure, String>> addTarget(
    String name,
    int? target, {
    DateTime? targetDate,
  });

  Future<Either<Failure, Unit>> addWishlistTarget({
    required String id,
    required String name,
    required int target,
    required int saved,
    String? link,
  });
}