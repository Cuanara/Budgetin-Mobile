import '../../domain/entities/wishlist.dart';
import 'wishlist_archive_widgets.dart';
import 'wishlist_detail_body.dart';

extension WishlistViewMappers on Wishlist {
  WishlistDetailData toDetailData() => WishlistDetailData(
        name: name,
        addedAt: createdAt,
        price: targetAmount,
        saved: savedAmount,
        delayTotalDays: delayDays,
        delayRemainingDays: remainingDelayDays,
        buyableFrom: delayEndsAt,
      );

  ArchivedWishlistItem toArchivedItem() => ArchivedWishlistItem(
        id: id,
        name: name,
        price: targetAmount,
        reason: isDelayOver
            ? 'Masa tunda berakhir, tidak jadi dibeli'
            : 'Diarsipkan sebelum masa tunda berakhir',
        // SEMENTARA: entity belum punya archivedAt, jadi pakai tanggal masa tunda berakhir
        archivedAt: delayEndsAt,
        delayDays: delayDays,
        isNew: DateTime.now().difference(delayEndsAt).inDays <= 7,
      );
}