import 'package:budgetin_mobile/features/notification/presentation/controllers/notification_controller.dart';
import 'package:get/get.dart';

import '../../data/datasources/google_auth_service.dart';
import '../../domain/repositories/auth_repository.dart';
import '../../domain/usecases/forgot_password_usecase.dart';
import '../../domain/usecases/login_google_usecase.dart';
import '../../domain/usecases/login_usecase.dart';
import '../../domain/usecases/logout_usecase.dart';
import '../../domain/usecases/register_usecase.dart';
import '../../domain/usecases/resend_otp_usecase.dart';
import '../../domain/usecases/reset_password_usecase.dart';
import '../../domain/usecases/verify_otp_usecase.dart';
import '../controllers/auth_controller.dart';
import '../controllers/verify_email_controller.dart';

class AuthBinding extends Bindings {
  @override
  void dependencies() {
    final repository = Get.find<AuthRepository>();

    Get.lazyPut(() => LoginUseCase(repository));
    Get.lazyPut(() => LoginGoogleUseCase(repository), fenix: true);
    Get.lazyPut(() => RegisterUseCase(repository));
    Get.lazyPut(() => LogoutUseCase(repository));
    Get.lazyPut(() => ForgotPasswordUseCase(repository), fenix: true);
    Get.lazyPut(() => ResetPasswordUseCase(repository), fenix: true);
    Get.lazyPut(() => VerifyOtpUseCase(repository), fenix: true);
    Get.lazyPut(() => ResendOtpUseCase(repository), fenix: true);

    Get.lazyPut(
      () => AuthController(
        loginUseCase: Get.find<LoginUseCase>(),
        loginGoogleUseCase: Get.find<LoginGoogleUseCase>(),
        registerUseCase: Get.find<RegisterUseCase>(),
        logoutUseCase: Get.find<LogoutUseCase>(),
        forgotPasswordUseCase: Get.find<ForgotPasswordUseCase>(),
        resetPasswordUseCase: Get.find<ResetPasswordUseCase>(),
        googleAuth: Get.find<GoogleAuthService>(),
        onAuthenticated: () async {
          if (Get.isRegistered<NotificationController>()) {
            await Get.find<NotificationController>().syncDeviceToken();
          }
        },
      ),
    );

    Get.lazyPut(
      () => VerifyEmailController(
        verifyOtpUseCase: Get.find<VerifyOtpUseCase>(),
        resendOtpUseCase: Get.find<ResendOtpUseCase>(),
      ),
    );
  }
}
