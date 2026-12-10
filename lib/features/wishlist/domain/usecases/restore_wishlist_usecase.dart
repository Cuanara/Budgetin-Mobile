import 'package:dartz/dartz.dart' show Either, Unit;
import '../../../../core/errors/failure.dart';
import '../../../../core/usecase/usecase.dart';
import '../repositories/wishlist_repository.dart';

class RestoreWishlistUseCase implements UseCase<Unit, String> {
  RestoreWishlistUseCase(this.repository);

  final WishlistRepository repository;

  @override
  Future<Either<Failure, Unit>> call(String id) =>
      repository.restoreWishlist(id);
}