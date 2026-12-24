import 'package:budgetin_mobile/features/auth/data/datasources/auth_local_datasource.dart';
import 'package:budgetin_mobile/features/auth/data/datasources/auth_remote_datasource.dart';
import 'package:budgetin_mobile/features/auth/domain/repositories/auth_repository.dart';
import 'package:budgetin_mobile/features/auth/domain/repositories/auth_repository_impl.dart';
import 'package:budgetin_mobile/features/savings/presentation/bindings/savings_binding.dart';
import 'package:budgetin_mobile/features/transactions/presentation/bindings/transaction_binding.dart';
import 'package:budgetin_mobile/features/wallets/presentation/bindings/wallet_binding.dart';
import 'package:budgetin_mobile/routes/app_routes.dart';
import 'package:budgetin_mobile/shared/bindings/account_binding.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/constants/app_constants.dart';
import '../../core/network/dio_client.dart';
import '../../features/auth/data/datasources/google_auth_service.dart';

class InitialBinding extends Bindings {
  @override
  void dependencies() {
    final prefs = Get.find<SharedPreferences>();
    final savedToken = prefs.getString(AppConstants.tokenKey)?.trim();

    late final DioClient dioClient;
    dioClient = DioClient(
      token: (savedToken != null && savedToken.isNotEmpty) ? savedToken : null,
      onRefreshToken: () async {
        final currentToken = prefs.getString(AppConstants.tokenKey)?.trim();
        if (currentToken == null || currentToken.isEmpty) return null;

        final remote = Get.find<AuthRemoteDataSource>();
        final authRes = await remote.refreshToken();
        final newToken = authRes.accessToken.trim();
        if (newToken.isEmpty) return null;

        await prefs.setString(AppConstants.tokenKey, newToken);
        dioClient.setToken(newToken);
        return newToken;
      },
      onClearSession: () async {
        await prefs.remove(AppConstants.tokenKey);
        dioClient.setToken(null);
      },
      onSessionExpired: () {
        // Saat masih di splash, jangan pindah. Splash yang menentukan tujuan.
        final route = Get.currentRoute;
        if (route == AppRoutes.splash || route == AppRoutes.login) return;

        Get.offAllNamed(AppRoutes.login);
      },
    );

    Get.put<DioClient>(dioClient, permanent: true);
    Get.put<AuthRemoteDataSource>(
      AuthRemoteDataSourceImpl(dioClient.dio),
      permanent: true,
    );
    Get.put<AuthLocalDataSource>(
      AuthLocalDataSourceImpl(prefs),
      permanent: true,
    );
    Get.put<AuthRepository>(
      AuthRepositoryImpl(
        remote: Get.find<AuthRemoteDataSource>(),
        local: Get.find<AuthLocalDataSource>(),
        dioClient: dioClient,
      ),
      permanent: true,
    );

    AccountBinding().dependencies();
    TransactionBinding().dependencies();
    SavingsBinding().dependencies();
    WalletBinding().dependencies();

    Get.put<GoogleAuthService>(GoogleAuthService(), permanent: true);
  }
}