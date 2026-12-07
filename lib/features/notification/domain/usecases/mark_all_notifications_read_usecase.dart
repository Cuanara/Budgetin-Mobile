import 'package:dartz/dartz.dart' show Either, Unit;
import '../../../../core/errors/failure.dart';
import '../../../../core/usecase/usecase.dart';
import '../repositories/notification_repository.dart';

class MarkAllNotificationsReadUseCase implements UseCase<Unit, NoParams> {
  MarkAllNotificationsReadUseCase(this.repository);

  final NotificationRepository repository;

  @override
  Future<Either<Failure, Unit>> call(NoParams params) =>
      repository.markAllAsRead();
}