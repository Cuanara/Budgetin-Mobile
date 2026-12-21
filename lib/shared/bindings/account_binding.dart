import 'package:budgetin_mobile/core/network/dio_client.dart';
import 'package:budgetin_mobile/features/notification/data/services/local_notification_service.dart';
import 'package:budgetin_mobile/features/notification/domain/usecases/delete_notification_usecase.dart';
import 'package:budgetin_mobile/features/profile/domain/usecases/change_password_usecase.dart';
import 'package:get/get.dart';

import '../../features/notification/data/datasources/notification_remote_datasource.dart';
import '../../features/notification/data/repositories/notification_repository_impl.dart';
import '../../features/notification/domain/repositories/notification_repository.dart';
import '../../features/notification/domain/usecases/get_notifications_usecase.dart';
import '../../features/notification/domain/usecases/mark_all_notifications_read_usecase.dart';
import '../../features/notification/domain/usecases/mark_notification_read_usecase.dart';
import '../../features/notification/presentation/controllers/notification_controller.dart';
import '../../features/profile/data/datasources/profile_remote_datasource.dart';
import '../../features/profile/data/repositories/profile_repository_impl.dart';
import '../../features/profile/domain/repositories/profile_repository.dart';
import '../../features/profile/domain/usecases/get_profile_usecase.dart';
import '../../features/profile/domain/usecases/update_notification_preference_usecase.dart';
import '../../features/profile/presentation/controllers/profile_controller.dart';

class AccountBinding extends Bindings {
  @override
  void dependencies() {
    // Notifikasi
    Get.lazyPut<NotificationRemoteDataSource>(
      () => NotificationRemoteDataSourceImpl(
        Get.find<DioClient>().dio,
        fallback: NotificationMockDataSource(),
      ),
      fenix: true,
    );
    Get.lazyPut<NotificationRepository>(
      () =>
          NotificationRepositoryImpl(Get.find<NotificationRemoteDataSource>()),
      fenix: true,
    );
    Get.lazyPut(
      () => GetNotificationsUseCase(Get.find<NotificationRepository>()),
      fenix: true,
    );
    Get.lazyPut(
      () => MarkNotificationReadUseCase(Get.find<NotificationRepository>()),
      fenix: true,
    );
    Get.lazyPut(
      () => MarkAllNotificationsReadUseCase(Get.find<NotificationRepository>()),
      fenix: true,
    );
    Get.lazyPut(
      () => DeleteNotificationUseCase(Get.find<NotificationRepository>()),
      fenix: true,
    );
    Get.lazyPut(
      () => NotificationController(
        Get.find<GetNotificationsUseCase>(),
        Get.find<MarkNotificationReadUseCase>(),
        Get.find<MarkAllNotificationsReadUseCase>(),
        Get.find<DeleteNotificationUseCase>(),
      ),
      fenix: true,
    );

    LocalNotificationService.instance.init(
      onTokenReady: (token, platform) =>
          Get.find<NotificationRemoteDataSource>().registerDeviceToken(
            token: token,
            platform: platform,
          ),
    );

    // Profil
    Get.lazyPut<ProfileRemoteDataSource>(
      () => ProfileRemoteDataSourceImpl(Get.find<DioClient>().dio),
      fenix: true,
    );
    Get.lazyPut<ProfileRepository>(
      () => ProfileRepositoryImpl(Get.find<ProfileRemoteDataSource>()),
      fenix: true,
    );
    Get.lazyPut<ChangePasswordUseCase>(
      () => ChangePasswordUseCase(Get.find<ProfileRepository>()),
      fenix: true,
    );
    Get.lazyPut(
      () => GetProfileUseCase(Get.find<ProfileRepository>()),
      fenix: true,
    );
    Get.lazyPut(
      () => UpdateNotificationPreferenceUseCase(Get.find<ProfileRepository>()),
      fenix: true,
    );
    Get.lazyPut<ProfileController>(
      () => ProfileController(
        Get.find<GetProfileUseCase>(),
        Get.find<UpdateNotificationPreferenceUseCase>(),
        Get.find<ChangePasswordUseCase>(),
        onPutProfile: (params) =>
            Get.find<ProfileRepository>().updateProfile(
              userId: params.userId,
              name: params.name,
              occupation: params.occupation,
              phoneNumber: params.phoneNumber,
            ),
        onPatchProfile: (params) =>
            Get.find<ProfileRepository>().patchProfile(
              userId: params.userId,
              name: params.name,
              occupation: params.occupation,
              phoneNumber: params.phoneNumber,
              avatarFilePath: params.avatarFilePath,
            ),
        onDeleteAvatar: () => Get.find<ProfileRepository>().deleteAvatar(),
      ),
      fenix: true,
    );
  }
}