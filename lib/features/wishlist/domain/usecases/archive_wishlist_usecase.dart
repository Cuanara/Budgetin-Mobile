import 'package:dartz/dartz.dart' show Either, Unit;

import '../../../../core/errors/failure.dart';
import '../../../../core/usecase/usecase.dart';
import '../repositories/wishlist_repository.dart';

/// "Tidak jadi" atau "Pindahkan ke Wishlist Tabungan".
class ArchiveWishlistUseCase implements UseCase<Unit, String> {
  ArchiveWishlistUseCase(this.repository);

  final WishlistRepository repository;

  @override
  Future<Either<Failure, Unit>> call(String id) =>
      repository.archiveWishlist(id);
}