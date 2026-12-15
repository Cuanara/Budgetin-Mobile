import 'package:budgetin_mobile/core/network/dio_client.dart';
import 'package:get/get.dart';

import '../../data/datasources/wallet_remote_datasource.dart';
import '../../data/repositories/wallet_repository_impl.dart';
import '../../domain/repositories/wallet_repository.dart';
import '../../domain/usecases/create_wallet_usecase.dart';
import '../../domain/usecases/get_wallets_usecase.dart';
import '../controllers/wallet_controller.dart';

class WalletBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<WalletRemoteDataSource>(
      () => WalletRemoteDataSourceImpl(
        Get.find<DioClient>().dio,
      ),
      fenix: true,
    );

    Get.lazyPut<WalletRepository>(
      () => WalletRepositoryImpl(
        Get.find<WalletRemoteDataSource>(),
      ),
      fenix: true,
    );

    Get.lazyPut<GetWalletsUseCase>(
      () => GetWalletsUseCase(
        Get.find<WalletRepository>(),
      ),
      fenix: true,
    );

    Get.lazyPut<CreateWalletUseCase>(
      () => CreateWalletUseCase(
        Get.find<WalletRepository>(),
      ),
      fenix: true,
    );

    Get.lazyPut<WalletController>(
      () => WalletController(
        Get.find<GetWalletsUseCase>(),
        Get.find<CreateWalletUseCase>(),
      ),
      fenix: true,
    );
  }
}