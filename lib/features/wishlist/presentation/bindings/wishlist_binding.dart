import 'package:budgetin_mobile/features/wishlist/domain/usecases/restore_wishlist_usecase.dart';
import 'package:budgetin_mobile/features/wishlist/domain/usecases/set_wishlist_reminder_usecase.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../data/datasources/wishlist_local_datasource.dart';
import '../../data/datasources/wishlist_remote_datasource.dart';
import '../../data/repositories/wishlist_repository_impl.dart';
import '../../domain/repositories/wishlist_repository.dart';
import '../../domain/usecases/add_wishlist_usecase.dart';
import '../../domain/usecases/archive_wishlist_usecase.dart';
import '../../domain/usecases/confirm_wishlist_purchase_usecase.dart';
import '../../domain/usecases/delete_wishlist_usecase.dart';
import '../../domain/usecases/get_wishlists_usecase.dart';
import '../controllers/wishlist_controller.dart';

class WishlistBinding extends Bindings {
  @override
  void dependencies() {
    // Slicing: data lokal. Saat fetching, ganti ke WishlistRemoteDataSourceImpl.
    Get.lazyPut<WishlistRemoteDataSource>(
      () => WishlistLocalDataSource(Get.find<SharedPreferences>()),
      fenix: true,
    );
    Get.lazyPut<WishlistRepository>(
      () => WishlistRepositoryImpl(Get.find<WishlistRemoteDataSource>()),
      fenix: true,
    );
    Get.lazyPut(
      () => GetWishlistsUseCase(Get.find<WishlistRepository>()),
      fenix: true,
    );
    Get.lazyPut(
      () => AddWishlistUseCase(Get.find<WishlistRepository>()),
      fenix: true,
    );
    Get.lazyPut(
      () => ConfirmWishlistPurchaseUseCase(Get.find<WishlistRepository>()),
      fenix: true,
    );
    Get.lazyPut(
      () => ArchiveWishlistUseCase(Get.find<WishlistRepository>()),
      fenix: true,
    );
    Get.lazyPut(
      () => DeleteWishlistUseCase(Get.find<WishlistRepository>()),
      fenix: true,
    );

    Get.lazyPut(
      () => SetWishlistReminderUseCase(Get.find<WishlistRepository>()),
      fenix: true,
    );
        Get.lazyPut(
      () => RestoreWishlistUseCase(Get.find<WishlistRepository>()),
      fenix: true,
    );

    Get.lazyPut(
      () => WishlistController(
        Get.find<GetWishlistsUseCase>(),
        Get.find<AddWishlistUseCase>(),
        Get.find<ConfirmWishlistPurchaseUseCase>(),
        Get.find<ArchiveWishlistUseCase>(),
        Get.find<DeleteWishlistUseCase>(),
        Get.find<SetWishlistReminderUseCase>(),
        Get.find<RestoreWishlistUseCase>(),
      ),
      fenix: true,
    );
  }
}
