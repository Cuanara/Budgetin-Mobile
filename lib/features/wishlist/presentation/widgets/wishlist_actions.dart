import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../routes/app_routes.dart';
import '../../../../shared/widgets/app_toast.dart';
import '../../../history/presentation/controllers/history_controller.dart';
import '../../../savings/presentation/controllers/savings_controller.dart';
import '../../../transactions/data/datasources/transaction_remote_datasource.dart';
import '../../../transactions/domain/entities/transaction_input.dart';
import '../../domain/entities/wishlist.dart';
import '../controllers/wishlist_controller.dart';
import 'archive_wishlist_dialog.dart';
import 'delete_wishlist_dialog.dart';
import 'restore_wishlist_dialog.dart';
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

  /// Arsipkan lalu tampilkan notifikasi hijau tua di bawah tanpa tombol Urungkan.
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

    final error = await controller.archiveWishlist(wishlist);

    if (error != null) {
      AppToast.error(error);
      return false;
    }

    if (!context.mounted) return true;

    showUndoToast(
      context,
      message: message ?? '${wishlist.name} diarsipkan',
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

  /// Pemulihan dari arsip dengan dialog konfirmasi berukuran seragam:
  /// - `toSavings`: jika masa tunda selesai & saldo cukup -> buka Wishlist (link pembelian tersedia untuk barang);
  ///   jika saldo belum cukup -> arahkan ke Tabungan.
  /// - `continueDelay`: lanjutkan masa tunda di Wishlist.
  Future<void> restoreFromArchive(
    BuildContext context,
    Wishlist wishlist, {
    required bool toSavings,
  }) async {
    final confirmed = await showRestoreWishlistDialog(
      context,
      name: wishlist.name,
      price: wishlist.targetAmount,
      mode: toSavings
          ? WishlistRestoreMode.toSavings
          : WishlistRestoreMode.continueDelay,
    );

    if (confirmed != true || !context.mounted) return;

    if (!toSavings) {
      final ok = await restore(id: wishlist.id, name: wishlist.name);
      if (ok && context.mounted) {
        controller.setTab(WishlistTab.active);
      }
      return;
    }

    final balance = controller.savingsBalance.value;
    final enough = balance >= wishlist.targetAmount;
    final delayFinished = wishlist.isDelayOver;

    if (delayFinished && enough) {
      final ok = await restore(id: wishlist.id, name: wishlist.name);
      if (!ok || !context.mounted) return;

      controller.setTab(WishlistTab.active);
      await Get.toNamed<dynamic>(
        AppRoutes.wishlistDetail,
        arguments: wishlist.id,
      );
      return;
    }

    await moveToSavings(wishlist);
    if (context.mounted) {
      Get.toNamed<dynamic>(AppRoutes.savings);
    }
  }

  /// Mewujudkan wishlist: mencatat ke riwayat pengeluaran & menghapus dari daftar aktif.
  Future<bool> fulfill(BuildContext context, Wishlist wishlist) async {
    try {
      if (Get.isRegistered<TransactionRemoteDataSource>()) {
        final remote = Get.find<TransactionRemoteDataSource>();
        final formOptions = await remote.getFormOptions();
        final defaultWalletId = formOptions.wallets.isNotEmpty
            ? formOptions.wallets.first.id
            : '';
        final defaultCategoryId = formOptions.expenseCategories.isNotEmpty
            ? formOptions.expenseCategories.first.id
            : '';

        if (defaultWalletId.isNotEmpty && defaultCategoryId.isNotEmpty) {
          await remote.create(
            TransactionInput(
              kind: TransactionKind.expense,
              amount: wishlist.targetAmount,
              title: 'Wishlist: ${wishlist.name}',
              category: wishlist.category == WishlistCategory.goods
                  ? 'Barang'
                  : 'Lainnya',
              categoryId: defaultCategoryId,
              walletId: defaultWalletId,
              source: 'Tabungan',
              date: DateTime.now(),
              note: 'Realisasi wishlist "${wishlist.name}"',
            ),
          );
        }
      }

      final error = await controller.remove(wishlist.id);
      if (error != null) {
        AppToast.error(error);
        return false;
      }

      if (Get.isRegistered<HistoryController>()) {
        await Get.find<HistoryController>().load(silent: true);
      }

      AppToast.success(
        '"${wishlist.name}" diwujudkan & masuk riwayat pengeluaran',
      );
      return true;
    } catch (e) {
      AppToast.error('Gagal mewujudkan wishlist: $e');
      return false;
    }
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
  /// Jika pilih Tidak -> langsung arsipkan (tidak peduli saldo cukup atau belum).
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
  /// Saldo kurang -> popup "Saldo belum cukup" (wajib dipilih, tidak bisa ditutup tanpa memilih).
  Future<void> checkBalance(BuildContext context, Wishlist wishlist) async {
    final balance = controller.savingsBalance.value;

    if (controller.canAfford(wishlist)) {
      final result = await showBalanceEnoughDialog(
        context,
        item: wishlist,
        balance: balance,
      );

      if (result == EnoughResult.buy &&
          wishlist.category == WishlistCategory.goods) {
        await openLink(wishlist);
      }

      return;
    }

    final goToSavings = await _showMandatoryNotEnoughDialog(
      context,
      wishlist,
      balance,
    );
    if (goToSavings == null || !context.mounted) return;

    if (goToSavings) {
      await controller.setReminder(wishlist.id, true);
      await moveToSavings(wishlist);
      if (context.mounted) {
        Get.toNamed<dynamic>(AppRoutes.savings);
      }
    } else {
      await archive(context, wishlist, confirm: false);
    }
  }

  Future<bool?> _showMandatoryNotEnoughDialog(
    BuildContext context,
    Wishlist wishlist,
    int balance,
  ) {
    final suggestionDays = wishlist.delayDays > 0 ? wishlist.delayDays : 7;

    return showDialog<bool>(
      context: context,
      barrierDismissible: false,
      barrierColor: Colors.black54,
      builder: (dialogContext) {
        return PopScope(
          canPop: false,
          child: BalanceNotEnoughDialogView(
            item: wishlist,
            balance: balance,
            suggestionDays: suggestionDays,
            initialRemind: true,
          ),
        );
      },
    );
  }

  /// Tambahkan wishlist ke fitur Tabungan.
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