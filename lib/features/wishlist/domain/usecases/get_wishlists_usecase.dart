import 'package:dartz/dartz.dart' show Either;

import '../../../../core/errors/failure.dart';
import '../../../../core/usecase/usecase.dart';
import '../entities/wishlist.dart';
import '../repositories/wishlist_repository.dart';

class GetWishlistsUseCase implements UseCase<List<Wishlist>, NoParams> {
  GetWishlistsUseCase(this.repository);

  final WishlistRepository repository;

  @override
  Future<Either<Failure, List<Wishlist>>> call(NoParams params) =>
      repository.getWishlists();
}