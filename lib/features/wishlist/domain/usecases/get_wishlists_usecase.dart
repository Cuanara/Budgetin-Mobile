import 'package:dartz/dartz.dart' show Either;

import '../../../../core/errors/failure.dart';
import '../../../../core/usecase/usecase.dart';
import '../entities/wishlist.dart';
import '../repositories/wishlist_repository.dart';

class GetWishlistsUseCase implements UseCase<List<Wishlist>, NoParams> {
  GetWishlistsUseCase(this.repository);

  final WishlistRepository repository;

  @override
  Future<Either<Failure, List<Wishlist>>> call(NoParams params) {
    return repository.getWishlists();
  }
}

class GetWishlistByIdUseCase implements UseCase<Wishlist, String> {
  GetWishlistByIdUseCase(this.repository);

  final WishlistRepository repository;

  @override
  Future<Either<Failure, Wishlist>> call(String id) {
    return repository.getWishlistById(id);
  }
}