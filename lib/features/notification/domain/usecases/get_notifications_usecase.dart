import 'package:dartz/dartz.dart' show Either;
import '../../../../core/errors/failure.dart';
import '../../../../core/usecase/usecase.dart';
import '../entities/app_notification.dart';
import '../repositories/notification_repository.dart';

class GetNotificationsUseCase
    implements UseCase<List<AppNotification>, NoParams> {
  GetNotificationsUseCase(this.repository);

  final NotificationRepository repository;

  @override
  Future<Either<Failure, List<AppNotification>>> call(NoParams params) =>
      repository.getNotifications();
}