import 'package:dartz/dartz.dart' show Either, Unit, unit;

import '../../../../core/errors/failure.dart';
import '../../../../core/errors/guard.dart';
import '../../domain/entities/wishlist.dart';
import '../../domain/entities/wishlist_input.dart';
import '../../domain/repositories/wishlist_repository.dart';
import '../datasources/wishlist_remote_datasource.dart';

class WishlistRepositoryImpl implements WishlistRepository {
  WishlistRepositoryImpl(this.remote);

  final WishlistRemoteDataSource remote;

  @override
  Future<Either<Failure, List<Wishlist>>> getWishlists() {
    return guardCall(() async {
      final models = await remote.getAll();
      return models.map((model) => model.toEntity()).toList();
    });
  }

  @override
  Future<Either<Failure, Wishlist>> getWishlistById(String id) {
    return guardCall(() async {
      final model = await remote.getById(id);
      return model.toEntity();
    });
  }

  @override
  Future<Either<Failure, Unit>> addWishlist(WishlistInput input) {
    return guardCall(() async {
      await remote.create(input);
      return unit;
    });
  }

  @override
  Future<Either<Failure, Unit>> confirmPurchase(String id) {
    return guardCall(() async {
      await remote.confirmPurchase(id);
      return unit;
    });
  }

  @override
  Future<Either<Failure, Unit>> archiveWishlist(String id) {
    return guardCall(() async {
      await remote.archive(id);
      return unit;
    });
  }

  @override
  Future<Either<Failure, Unit>> restoreWishlist(String id) {
    return guardCall(() async {
      await remote.restore(id);
      return unit;
    });
  }

  @override
  Future<Either<Failure, Unit>> deleteWishlist(String id) {
    return guardCall(() async {
      await remote.delete(id);
      return unit;
    });
  }

  @override
  Future<Either<Failure, Unit>> setReminder(String id, bool enabled) {
    return guardCall(() async {
      await remote.setReminder(id, enabled);
      return unit;
    });
  }
}