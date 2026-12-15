import 'package:get/get.dart';

import '../../domain/entities/wallet.dart';
import '../../domain/usecases/create_wallet_usecase.dart';
import '../../domain/usecases/get_wallets_usecase.dart';

class WalletController extends GetxController {
  WalletController(
    this.getWalletsUseCase,
    this.createWalletUseCase,
  );

  final GetWalletsUseCase getWalletsUseCase;
  final CreateWalletUseCase createWalletUseCase;

  final wallets = <Wallet>[].obs;
  final isLoading = false.obs;
  final errorMessage = RxnString();

  @override
  void onInit() {
    super.onInit();
    fetchWallets();
  }

  Future<void> fetchWallets() async {
    isLoading.value = true;
    errorMessage.value = null;

    final result = await getWalletsUseCase();

    result.fold(
      (failure) {
        errorMessage.value = failure.message;
      },
      (data) {
        wallets.assignAll(data);
      },
    );

    isLoading.value = false;
  }

  Future<bool> createWallet(String name) async {
    final trimmedName = name.trim();

    if (trimmedName.isEmpty) {
      errorMessage.value = 'Nama wallet tidak boleh kosong.';
      return false;
    }

    errorMessage.value = null;

    final result = await createWalletUseCase(trimmedName);

    return result.fold(
      (failure) {
        errorMessage.value = failure.message;
        return false;
      },
      (wallet) {
        wallets.add(wallet);
        return true;
      },
    );
  }
}