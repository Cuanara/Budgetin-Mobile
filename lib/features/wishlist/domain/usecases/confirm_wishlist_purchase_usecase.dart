import 'package:dartz/dartz.dart' show Either, Unit;

import '../../../../core/errors/failure.dart';
import '../../../../core/usecase/usecase.dart';
import '../repositories/wishlist_repository.dart';

/// Tombol "Jadi" setelah masa tunda berakhir.
class ConfirmWishlistPurchaseUseCase implements UseCase<Unit, String> {
  ConfirmWishlistPurchaseUseCase(this.repository);

  final WishlistRepository repository;

  @override
  Future<Either<Failure, Unit>> call(String id) =>
      repository.confirmPurchase(id);
}