import 'package:budgetin_mobile/features/auth/presentation/screens/forgot_password_screen.dart';
import 'package:budgetin_mobile/features/auth/presentation/screens/password_updated_screen.dart';
import 'package:budgetin_mobile/features/auth/presentation/screens/reset_link_sent_screen.dart';
import 'package:budgetin_mobile/features/auth/presentation/screens/reset_password_otp_screen.dart';
import 'package:budgetin_mobile/features/auth/presentation/screens/reset_password_screen.dart';
import 'package:budgetin_mobile/features/auth/presentation/screens/verify_email_screen.dart';
import 'package:budgetin_mobile/features/auth/presentation/screens/verify_email_success_screen.dart';
import 'package:budgetin_mobile/features/budget/presentation/bindings/budget_binding.dart';
import 'package:budgetin_mobile/features/budget/presentation/screens/budget_history_screen.dart';
import 'package:budgetin_mobile/features/budget/presentation/screens/budget_screen.dart';
import 'package:budgetin_mobile/features/dashboard/presentation/bindings/dashboard_binding.dart';
import 'package:budgetin_mobile/features/dashboard/presentation/screen/dashboard_screen.dart';
import 'package:budgetin_mobile/features/history/presentation/bindings/history_binding.dart';
import 'package:budgetin_mobile/features/history/presentation/screens/history_screen.dart';
import 'package:budgetin_mobile/features/notification/presentation/screens/notification_screen.dart';
import 'package:budgetin_mobile/features/onboarding/presentation/bindings/onboarding_binding.dart';
import 'package:budgetin_mobile/features/onboarding/presentation/screens/onboarding_screen.dart';
import 'package:budgetin_mobile/features/profile/presentation/screens/change_password_screen.dart';
import 'package:budgetin_mobile/features/profile/presentation/screens/profile_screen.dart';
import 'package:budgetin_mobile/features/savings/presentation/bindings/savings_binding.dart';
import 'package:budgetin_mobile/features/savings/presentation/screens/savings_all_screen.dart';
import 'package:budgetin_mobile/features/savings/presentation/screens/savings_screen.dart';
import 'package:budgetin_mobile/features/splash/presentation/screens/splash_screen.dart';
import 'package:budgetin_mobile/features/wishlist/presentation/bindings/wishlist_binding.dart';
import 'package:budgetin_mobile/features/wishlist/presentation/screens/wishlist_detail_screen.dart';
import 'package:budgetin_mobile/features/wishlist/presentation/screens/wishlist_screen.dart';
import 'package:budgetin_mobile/shared/bindings/account_binding.dart';
import 'package:get/get.dart';

import '../features/auth/presentation/bindings/auth_binding.dart';
import '../features/auth/presentation/screens/login_screen.dart';
import '../features/auth/presentation/screens/register_screen.dart';
import 'app_routes.dart';

class AppPages {
  AppPages._();

  static final pages = <GetPage>[
    GetPage(name: AppRoutes.splash, page: () => const SplashScreen()),
    GetPage(
      name: AppRoutes.login,
      page: () => const LoginScreen(),
      binding: AuthBinding(),
    ),
    GetPage(
      name: AppRoutes.register,
      page: () => const RegisterScreen(),
      binding: AuthBinding(),
    ),
    GetPage(
      name: AppRoutes.verifyEmail,
      page: () => const VerifyEmailScreen(),
      binding: AuthBinding(),
    ),
    GetPage(
      name: AppRoutes.forgotPassword,
      page: () => const ForgotPasswordScreen(),
      binding: AuthBinding(),
    ),
    GetPage(
      name: AppRoutes.forgotPasswordSent,
      page: () => const ResetLinkSentScreen(),
    ),
    GetPage(
      name: AppRoutes.resetPassword,
      page: () => const ResetPasswordScreen(),
      binding: AuthBinding(),
    ),
    GetPage(
      name: AppRoutes.passwordUpdated,
      page: () => const PasswordUpdatedScreen(),
    ),
    GetPage(
      name: AppRoutes.dashboard,
      page: () => const DashboardScreen(),
      bindings: [AuthBinding(), DashboardBinding(), AccountBinding()],
    ),
    GetPage(
      name: AppRoutes.profile,
      page: () => const ProfileScreen(),
      binding: AccountBinding(),
    ),
    GetPage(
      name: AppRoutes.changePassword,
      page: () => const ChangePasswordScreen(),
    ),
    GetPage(
      name: AppRoutes.notifications,
      page: () => const NotificationScreen(),
    ),
    GetPage(
      name: AppRoutes.wishlist,
      page: () => const WishlistScreen(),
      binding: WishlistBinding(),
    ),
    GetPage(
      name: AppRoutes.wishlistDetail,
      page: () => const WishlistDetailScreen(),
    ),
    GetPage(
      name: AppRoutes.budget,
      page: () => const BudgetScreen(),
      binding: BudgetBinding(),
    ),
    GetPage(
      name: AppRoutes.budgetHistory,
      page: () => const BudgetHistoryScreen(),
      binding: BudgetBinding(),
    ),
    GetPage(
      name: AppRoutes.savings,
      page: () => const SavingsScreen(),
      binding: SavingsBinding(),
    ),
    GetPage(
      name: AppRoutes.savingsAll,
      page: () => const SavingsAllScreen(),
      binding: SavingsBinding(),
    ),
    GetPage(
      name: AppRoutes.history,
      page: () => const HistoryScreen(),
      binding: HistoryBinding(),
    ),
    GetPage(
      name: AppRoutes.onboarding,
      page: () => const OnboardingScreen(),
      binding: OnboardingBinding(),
    ),
    GetPage(
      name: AppRoutes.verifyEmailSuccess,
      page: () => const VerifyEmailSuccessScreen(),
    ),
    GetPage(
      name: AppRoutes.resetPasswordOtp,
      page: () => const ResetPasswordOtpScreen(),
      binding: AuthBinding(),
    ),
  ];
}
