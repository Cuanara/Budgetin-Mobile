import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../shared/widgets/app_toast.dart';
import '../../../savings/presentation/controllers/savings_controller.dart';
import '../../domain/entities/wishlist.dart';
import '../controllers/wishlist_controller.dart';
import 'archive_wishlist_dialog.dart';
import 'delete_wishlist_dialog.dart';
import 'undo_toast.dart';
import 'wishlist_popups.dart';

class WishlistActions {
  const WishlistActions(this.controller);

  final WishlistController controller;

  /// Tampilkan popup keputusan satu per satu untuk wishlist
  /// yang masa tundanya berakhir dan belum diputuskan.
  Future<void> decideAllPending(BuildContext context) async {
    final pendingIds = controller.pendingItems.map((item) => item.id).toList();

    for (final id in pendingIds) {
      if (!context.mounted) return;

      final item = controller.byId(id);

      if (item == null ||
          item.status != WishlistStatus.active ||
          !item.isDelayOver ||
          item.delayDecided) {
        continue;
      }

      final keep = await showDelayEndedDialog(context, item: item);

      if (keep == null || !context.mounted) return;

      if (!keep) {
        final archived = await archive(context, item, confirm: false);

        if (!archived) return;
        continue;
      }

      final success = await _acceptAndCheckBalance(context, item);
      if (!success) return;
    }
  }

  /// Arsipkan lalu tampilkan toast "Urungkan".
  Future<bool> archive(
    BuildContext context,
    Wishlist wishlist, {
    String? message,
    bool confirm = true,
  }) async {
    if (confirm) {
      final confirmed = await showArchiveWishlistDialog(context);

      if (confirmed != true || !context.mounted) {
        return false;
      }
    }

    final error = await controller.archive(wishlist.id);

    if (error != null) {
      AppToast.error(error);
      return false;
    }

    if (!context.mounted) return true;

    showUndoToast(
      context,
      message: message ?? '${wishlist.name} diarsipkan',
      onUndo: () async {
        final restoreError = await controller.restore(wishlist.id);

        if (restoreError != null) {
          AppToast.error(restoreError);
        }
      },
    );

    return true;
  }

  /// Kembalikan wishlist ke daftar aktif.
  Future<bool> restore({required String id, required String name}) async {
    final error = await controller.restore(id);

    if (error != null) {
      AppToast.error(error);
      return false;
    }

    AppToast.success('$name dikembalikan ke wishlist');
    return true;
  }

  /// Tampilkan dialog konfirmasi lalu hapus wishlist.
  Future<bool> delete(
    BuildContext context, {
    required String id,
    required String name,
    required int price,
  }) async {
    final confirmed = await showDeleteWishlistDialog(
      context,
      name: name,
      price: price,
    );

    if (confirmed != true) return false;

    final error = await controller.remove(id);

    if (error != null) {
      AppToast.error(error);
      return false;
    }

    AppToast.success('Wishlist dihapus');
    return true;
  }

  /// Buka link pembelian di browser eksternal.
  Future<void> openLink(Wishlist wishlist) async {
    final link = wishlist.link?.trim();

    if (link == null || link.isEmpty) {
      AppToast.error('Wishlist ini belum punya link pembelian');
      return;
    }

    final normalizedLink =
        RegExp(r'^https?://', caseSensitive: false).hasMatch(link)
        ? link
        : 'https://$link';

    final uri = Uri.tryParse(normalizedLink);

    if (uri == null ||
        uri.host.isEmpty ||
        (uri.scheme != 'https' && uri.scheme != 'http')) {
      AppToast.error('Link pembelian tidak valid');
      return;
    }

    try {
      final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);

      if (!opened) {
        AppToast.error('Link pembelian tidak dapat dibuka');
      }
    } catch (_) {
      AppToast.error('Link pembelian tidak dapat dibuka');
    }
  }

  /// "Masih": tandai keputusan, lalu cek saldo.
  Future<void> accept(BuildContext context, Wishlist wishlist) async {
    await _acceptAndCheckBalance(context, wishlist);
  }

  Future<bool> _acceptAndCheckBalance(
    BuildContext context,
    Wishlist wishlist,
  ) async {
    final error = await controller.confirmPurchase(wishlist.id);

    if (error != null) {
      AppToast.error(error);
      return false;
    }

    if (!context.mounted) return false;

    await checkBalance(context, wishlist);
    return true;
  }

  /// Popup "Masa tunda berakhir" untuk satu wishlist.
  Future<void> decide(BuildContext context, Wishlist wishlist) async {
    final keep = await showDelayEndedDialog(context, item: wishlist);

    if (keep == null || !context.mounted) return;

    if (!keep) {
      await archive(context, wishlist, confirm: false);
      return;
    }

    await accept(context, wishlist);
  }

  /// Saldo cukup -> popup "Saldo kamu cukup".
  /// Saldo kurang -> popup "Saldo belum cukup".
  Future<void> checkBalance(BuildContext context, Wishlist wishlist) async {
    final balance = controller.savingsBalance.value;

    if (controller.canAfford(wishlist)) {
      final result = await showBalanceEnoughDialog(
        context,
        item: wishlist,
        balance: balance,
      );

      if (result == EnoughResult.buy) {
        await openLink(wishlist);
      }

      return;
    }

    final remind = await showBalanceNotEnoughDialog(
      context,
      item: wishlist,
      balance: balance,
      suggestionDays: WishlistController.suggestionDays,
      initialRemind: wishlist.remindWhenFunded,
    );

    if (remind == null) return;

    final error = await controller.setReminder(wishlist.id, remind);

    if (error != null) {
      AppToast.error(error);
    } else {
      AppToast.success(
        remind ? 'Kami kabari saat saldo cukup' : 'Pengingat dimatikan',
      );
    }
  }

  /// Tambahkan wishlist ke fitur Tabungan.
  ///
  /// Wishlist tetap ada di Wishlist. Setelah sukses, tombol tambah
  /// disembunyikan untuk sesi aplikasi yang sedang berjalan.
  Future<bool> moveToSavings(Wishlist wishlist) async {
    if (controller.hasBeenAddedToSavings(wishlist.id)) {
      return true;
    }

    final error = await Get.find<SavingsController>().addWishlist(
      id: wishlist.id,
      name: wishlist.name,
      target: wishlist.targetAmount,
      saved: wishlist.savedAmount,
      link: wishlist.link,
    );

    if (error != null) {
      AppToast.error(error);
      return false;
    }

    controller.markAddedToSavings(wishlist.id);

    AppToast.success('"${wishlist.name}" ditambahkan ke Tabungan');

    return true;
  }
}
