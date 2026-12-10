import 'package:dartz/dartz.dart' show Either, Unit;

import '../../../../core/errors/failure.dart';
import '../../../../core/usecase/usecase.dart';
import '../entities/wishlist_input.dart';
import '../repositories/wishlist_repository.dart';

class AddWishlistUseCase implements UseCase<Unit, WishlistInput> {
  AddWishlistUseCase(this.repository);

  final WishlistRepository repository;

  @override
  Future<Either<Failure, Unit>> call(WishlistInput input) =>
      repository.addWishlist(input);
}