import 'package:budgetin_mobile/features/savings/domain/usecases/get_savings_usecase.dart';
import 'package:get/get.dart';

import '../../../../core/network/dio_client.dart';
import '../../data/datasources/wishlist_remote_datasource.dart';
import '../../data/repositories/wishlist_repository_impl.dart';
import '../../domain/repositories/wishlist_repository.dart';
import '../../domain/usecases/add_wishlist_usecase.dart';
import '../../domain/usecases/archive_wishlist_usecase.dart';
import '../../domain/usecases/confirm_wishlist_purchase_usecase.dart';
import '../../domain/usecases/delete_wishlist_usecase.dart';
import '../../domain/usecases/get_wishlists_usecase.dart';
import '../../domain/usecases/restore_wishlist_usecase.dart';
import '../../domain/usecases/set_wishlist_reminder_usecase.dart';
import '../controllers/wishlist_controller.dart';

class WishlistBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<WishlistRemoteDataSource>(
      () => WishlistRemoteDataSourceImpl(
        Get.find<DioClient>().dio,
      ),
      fenix: true,
    );

    Get.lazyPut<WishlistRepository>(
      () => WishlistRepositoryImpl(
        Get.find<WishlistRemoteDataSource>(),
      ),
      fenix: true,
    );

    Get.lazyPut<GetWishlistsUseCase>(
      () => GetWishlistsUseCase(
        Get.find<WishlistRepository>(),
      ),
      fenix: true,
    );

    Get.lazyPut<GetWishlistByIdUseCase>(
      () => GetWishlistByIdUseCase(
        Get.find<WishlistRepository>(),
      ),
      fenix: true,
    );

    Get.lazyPut<AddWishlistUseCase>(
      () => AddWishlistUseCase(
        Get.find<WishlistRepository>(),
      ),
      fenix: true,
    );

    Get.lazyPut<ConfirmWishlistPurchaseUseCase>(
      () => ConfirmWishlistPurchaseUseCase(
        Get.find<WishlistRepository>(),
      ),
      fenix: true,
    );

    Get.lazyPut<ArchiveWishlistUseCase>(
      () => ArchiveWishlistUseCase(
        Get.find<WishlistRepository>(),
      ),
      fenix: true,
    );

    Get.lazyPut<DeleteWishlistUseCase>(
      () => DeleteWishlistUseCase(
        Get.find<WishlistRepository>(),
      ),
      fenix: true,
    );

    Get.lazyPut<SetWishlistReminderUseCase>(
      () => SetWishlistReminderUseCase(
        Get.find<WishlistRepository>(),
      ),
      fenix: true,
    );

    Get.lazyPut<RestoreWishlistUseCase>(
      () => RestoreWishlistUseCase(
        Get.find<WishlistRepository>(),
      ),
      fenix: true,
    );

    Get.lazyPut<WishlistController>(
      () => WishlistController(
        Get.find<GetWishlistsUseCase>(),
        Get.find<GetWishlistByIdUseCase>(),
        Get.find<AddWishlistUseCase>(),
        Get.find<ConfirmWishlistPurchaseUseCase>(),
        Get.find<ArchiveWishlistUseCase>(),
        Get.find<DeleteWishlistUseCase>(),
        Get.find<SetWishlistReminderUseCase>(),
        Get.find<RestoreWishlistUseCase>(),
        Get.find<GetSavingsUseCase>(),
      ),
      fenix: true,
    );
  }
}