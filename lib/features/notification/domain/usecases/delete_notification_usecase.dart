import 'package:dartz/dartz.dart' show Either, Unit;
import '../../../../core/errors/failure.dart';
import '../../../../core/usecase/usecase.dart';
import '../repositories/notification_repository.dart';

class DeleteNotificationUseCase implements UseCase<Unit, String> {
  DeleteNotificationUseCase(this.repository);

  final NotificationRepository repository;

  @override
  Future<Either<Failure, Unit>> call(String id) =>
      repository.deleteNotification(id);
}