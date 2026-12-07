import 'package:dartz/dartz.dart' show Either, Unit, unit;

import '../../../../core/errors/failure.dart';
import '../../../../core/errors/guard.dart';
import '../../domain/entities/savings_overview.dart';
import '../../domain/repositories/savings_repository.dart';
import '../datasources/savings_remote_datasource.dart';

class SavingsRepositoryImpl implements SavingsRepository {
  SavingsRepositoryImpl(this.remote);

  final SavingsRemoteDataSource remote;

  @override
  Future<Either<Failure, SavingsOverview>> getOverview() {
    return guardCall(() async => (await remote.getOverview()).toEntity());
  }

  @override
  Future<Either<Failure, String>> addTarget(String name, int? target) {
    return guardCall(() => remote.addTarget(name, target));
  }

  @override
  Future<Either<Failure, Unit>> deposit(String targetId, int amount) {
    return guardCall(() async {
      await remote.deposit(targetId, amount);
      return unit;
    });
  }

  @override
  Future<Either<Failure, Unit>> addWishlistTarget({
    required String id,
    required String name,
    required int target,
    required int saved,
    String? link,
  }) {
    return guardCall(() async {
      await remote.addWishlistTarget(
        id: id,
        name: name,
        target: target,
        saved: saved,
        link: link,
      );
      return unit;
    });
  }
}