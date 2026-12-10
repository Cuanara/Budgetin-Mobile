import '../../domain/entities/wishlist_input.dart';
import '../models/wishlist_model.dart';

abstract class WishlistRemoteDataSource {
  Future<List<WishlistModel>> getAll();
  Future<void> create(WishlistInput input);
  Future<void> confirmPurchase(String id);
  Future<void> archive(String id);
  Future<void> delete(String id);
  Future<void> setReminder(String id, bool enabled);
  Future<void> restore(String id);
}

// TODO: WishlistRemoteDataSourceImpl (Dio) dibuat saat endpoint wishlist siap.