import 'package:dartz/dartz.dart' show Either, Unit;

import '../../../../core/errors/failure.dart';
import '../../../../core/usecase/usecase.dart';
import '../repositories/savings_repository.dart';

class WishlistToSavingsParams {
  const WishlistToSavingsParams({
    required this.id,
    required this.name,
    required this.target,
    required this.saved,
    this.link,
  });

  final String id;
  final String name;
  final int target;
  final int saved;
  final String? link;
}

class AddWishlistToSavingsUseCase
    implements UseCase<Unit, WishlistToSavingsParams> {
  AddWishlistToSavingsUseCase(this.repository);

  final SavingsRepository repository;

  @override
  Future<Either<Failure, Unit>> call(WishlistToSavingsParams p) =>
      repository.addWishlistTarget(
        id: p.id,
        name: p.name,
        target: p.target,
        saved: p.saved,
        link: p.link,
      );
}