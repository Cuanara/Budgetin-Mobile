import 'package:dartz/dartz.dart' show Either, Unit;

import '../../../../core/errors/failure.dart';
import '../../../../core/usecase/usecase.dart';
import '../repositories/wishlist_repository.dart';

class SetReminderParams {
  const SetReminderParams(this.id, this.enabled);

  final String id;
  final bool enabled;
}

/// Toggle "Kabari aku saat saldo cukup".
class SetWishlistReminderUseCase implements UseCase<Unit, SetReminderParams> {
  SetWishlistReminderUseCase(this.repository);

  final WishlistRepository repository;

  @override
  Future<Either<Failure, Unit>> call(SetReminderParams params) =>
      repository.setReminder(params.id, params.enabled);
}