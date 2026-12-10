import 'package:dartz/dartz.dart' show Either, Unit;

import '../../../../core/errors/failure.dart';
import '../entities/wishlist.dart';
import '../entities/wishlist_input.dart';

abstract class WishlistRepository {
  Future<Either<Failure, List<Wishlist>>> getWishlists();

  Future<Either<Failure, Wishlist>> getWishlistById(String id);

  Future<Either<Failure, Unit>> addWishlist(WishlistInput input);

  Future<Either<Failure, Unit>> confirmPurchase(String id);

  Future<Either<Failure, Unit>> archiveWishlist(String id);

  Future<Either<Failure, Unit>> restoreWishlist(String id);

  Future<Either<Failure, Unit>> deleteWishlist(String id);

  Future<Either<Failure, Unit>> setReminder(String id, bool enabled);
}