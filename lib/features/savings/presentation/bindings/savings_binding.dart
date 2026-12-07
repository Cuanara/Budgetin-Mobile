import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../data/datasources/savings_local_datasource.dart';
import '../../data/datasources/savings_remote_datasource.dart';
import '../../data/repositories/savings_repository_impl.dart';
import '../../domain/repositories/savings_repository.dart';
import '../../domain/usecases/add_savings_target_usecase.dart';
import '../../domain/usecases/add_wishlist_to_savings_usecase.dart';
import '../../domain/usecases/deposit_savings_usecase.dart';
import '../../domain/usecases/get_savings_usecase.dart';
import '../controllers/savings_controller.dart';

class SavingsBinding extends Bindings {
  @override
  void dependencies() {
    // Slicing: data lokal. Saat fetching, ganti ke SavingsRemoteDataSourceImpl.
    Get.lazyPut<SavingsRemoteDataSource>(
      () => SavingsLocalDataSource(Get.find<SharedPreferences>()),
      fenix: true,
    );
    Get.lazyPut<SavingsRepository>(
      () => SavingsRepositoryImpl(Get.find<SavingsRemoteDataSource>()),
      fenix: true,
    );
    Get.lazyPut(
      () => GetSavingsUseCase(Get.find<SavingsRepository>()),
      fenix: true,
    );
    Get.lazyPut(
      () => AddSavingsTargetUseCase(Get.find<SavingsRepository>()),
      fenix: true,
    );
    Get.lazyPut(
      () => DepositSavingsUseCase(Get.find<SavingsRepository>()),
      fenix: true,
    );
    Get.lazyPut(
      () => AddWishlistToSavingsUseCase(Get.find<SavingsRepository>()),
      fenix: true,
    );
    Get.lazyPut(
      () => SavingsController(
        Get.find<GetSavingsUseCase>(),
        Get.find<AddSavingsTargetUseCase>(),
        Get.find<DepositSavingsUseCase>(),
        Get.find<AddWishlistToSavingsUseCase>(),
      ),
      fenix: true,
    );
  }
}