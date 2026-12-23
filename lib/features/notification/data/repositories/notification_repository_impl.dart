import 'package:dartz/dartz.dart' show Either, Unit, unit;
import '../../../../core/errors/failure.dart';
import '../../../../core/errors/guard.dart';
import '../../domain/entities/app_notification.dart';
import '../../domain/repositories/notification_repository.dart';
import '../datasources/notification_remote_datasource.dart';

class NotificationRepositoryImpl implements NotificationRepository {
  NotificationRepositoryImpl(this.remote);

  final NotificationRemoteDataSource remote;

  @override
  Future<Either<Failure, List<AppNotification>>> getNotifications() {
    return guardCall(() => remote.getNotifications());
  }

  @override
  Future<Either<Failure, Unit>> markAsRead(String id) {
    return guardCall(() async {
      await remote.markAsRead(id);
      return unit;
    });
  }

  @override
  Future<Either<Failure, Unit>> markAllAsRead() {
    return guardCall(() async {
      await remote.markAllAsRead();
      return unit;
    });
  }

  @override
  Future<Either<Failure, Unit>> deleteNotification(String id) {
    return guardCall(() async {
      await remote.deleteNotification(id);
      return unit;
    });
  }

  @override
  Future<Either<Failure, Unit>> registerDeviceToken({
    required String token,
    required String platform,
  }) {
    return guardCall(() async {
      await remote.registerDeviceToken(token: token, platform: platform);
      return unit;
    });
  }
}