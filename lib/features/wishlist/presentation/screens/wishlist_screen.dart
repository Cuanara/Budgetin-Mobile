import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/formatter.dart';
import '../../../../routes/app_routes.dart';
import '../../../../shared/navigation/bottom_nav_router.dart';
import '../../../../shared/widgets/app_bottom_nav.dart';
import '../../../../shared/widgets/app_page_header.dart';
import '../../../../shared/widgets/app_toast.dart';
import '../../../notification/presentation/widgets/notification_bell.dart';
import '../../../profile/presentation/widgets/account_menu_button.dart';
import '../../domain/entities/wishlist.dart';
import '../controllers/wishlist_controller.dart';
import '../widgets/delay_ended_banner.dart';
import '../widgets/undo_toast.dart';
import '../widgets/wishlist_actions.dart';
import '../widgets/wishlist_archive_widgets.dart';
import '../widgets/wishlist_card.dart';
import '../widgets/wishlist_form_dialog.dart';
import '../widgets/wishlist_savings_card.dart';
import '../widgets/wishlist_sort_filter.dart';
import '../widgets/wishlist_view_mappers.dart';

class WishlistScreen extends GetView<WishlistController> {
  const WishlistScreen({super.key});

  static const double _maxWidth = 480;

  WishlistActions get _actions => WishlistActions(controller);

  Future<void> _openForm(BuildContext context) async {
    final input = await showWishlistFormDialog(context);
    if (input == null) return;

    final error = await controller.add(input);

    if (error != null) {
      AppToast.error(error);
    } else {
      AppToast.success('Wishlist berhasil disimpan');
    }
  }

  /// Dipanggil saat halaman dibuka dari notifikasi.
  Future<void> _handleLaunch(BuildContext context) async {
    final args = Get.arguments;
    if (args is! Map) return;

    final id = args['wishlistId']?.toString();
    final popup = args['popup']?.toString();

    if (id == null || popup == null) return;

    await controller.load();

    final wishlist = controller.byId(id);
    if (wishlist == null || wishlist.status != WishlistStatus.active) return;
    if (!context.mounted) return;

    if (popup == 'delayEnded' && !wishlist.delayDecided) {
      await _actions.decide(context, wishlist);
    } else if (popup == 'balanceEnough') {
      await _actions.checkBalance(context, wishlist);
    }
  }

  /// Membuka detail dan memproses hasil arsip/pemulihan setelah detail ditutup.
  Future<void> _openDetail(
  BuildContext context,
  Wishlist wishlist,
) async {
  final dynamic result = await Get.toNamed<dynamic>(
    AppRoutes.wishlistDetail,
    arguments: wishlist.id,
  );

  if (!context.mounted) return;

  if (result == 'archived') {
    controller.setTab(WishlistTab.archived);
  } else if (result == 'restored') {
    controller.setTab(WishlistTab.active);

    showUndoToast(
      context,
      message: '${wishlist.name} dikembalikan ke Wishlist',
      onUndo: () => _undoRestore(context, wishlist.id),
    );
  }
}

  /// Tombol Urungkan pada toast pemulihan akan mengarsipkan kembali item.
  Future<void> _undoRestore(
    BuildContext context,
    String wishlistId,
  ) async {
    if (!context.mounted) return;

    final wishlist = controller.byId(wishlistId);
    if (wishlist == null || wishlist.status != WishlistStatus.active) return;

    final archived = await _actions.archive(
      context,
      wishlist,
      confirm: false,
    );

    if (archived && context.mounted) {
      controller.setTab(WishlistTab.archived);
    }
  }

  Widget _tabs({required bool isArchive}) {
    return SizedBox(
      height: 40,
      child: WishlistTabSwitcher(
        activeCount: controller.activeCount,
        archivedCount: controller.archivedCount,
        showArchived: isArchive,
        onChanged: (archive) {
          controller.setTab(
            archive ? WishlistTab.archived : WishlistTab.active,
          );
        },
      ),
    );
  }

  Widget _buildArchiveContent(
    BuildContext context,
    List<Wishlist> archived,
  ) {
    return Column(
      key: const ValueKey('wishlist-archive-content'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            _AddCircleButton(
              onTap: () => _openForm(context),
            ),
            const Spacer(),
            _tabs(isArchive: true),
          ],
        ),
        const SizedBox(height: 12),
        WishlistArchiveList(
          items: [
            for (final wishlist in archived) wishlist.toArchivedItem(),
          ],
          onDetail: (item) {
            final wishlist = controller.byId(item.id);
            if (wishlist != null) {
              _openDetail(context, wishlist);
            }
          },
          onDelete: (item) {
            _actions.delete(
              context,
              id: item.id,
              name: item.name,
              price: item.price,
            );
          },
        ),
      ],
    );
  }

  Widget _buildActiveContent(
    BuildContext context, {
    required List<Wishlist> list,
    required int pendingCount,
    required bool focusPending,
  }) {
    return Column(
      key: const ValueKey('wishlist-active-content'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            _AddCircleButton(
              onTap: () => _openForm(context),
            ),
            const Spacer(),
            _tabs(isArchive: false),
          ],
        ),
        const SizedBox(height: 12),

        if (pendingCount > 0 && !focusPending) ...[
          DelayEndedBanner(
            count: pendingCount,
            singleName: pendingCount == 1
                ? controller.pendingItems.first.name
                : null,
            onView: () {
              _actions.decideAllPending(context);
            },
          ),
          const SizedBox(height: 12),
        ],

        if (focusPending) ...[
          _PendingFilterNotice(
            count: pendingCount,
            onClear: () {
              controller.showPendingOnly(false);
            },
          ),
          const SizedBox(height: 12),
        ],

        WishlistSavingsCard(
          balance: controller.savingsBalance.value,
          needMore: controller.needMore,
        ),
        const SizedBox(height: 12),

        // Opsi Urutkan terbuka inline di bawah baris pencarian.
        const WishlistSearchRow(),
        const SizedBox(height: 12),

        if (list.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 40),
            child: Text(
              'Belum ada wishlist.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                color: AppColors.textSecondary,
              ),
            ),
          )
        else
          for (final wishlist in list)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: WishlistCard(
                item: wishlist,
                onDetail: () => _openDetail(context, wishlist),
              ),
            ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return _LaunchHandler(
      onLaunch: _handleLaunch,
      child: Scaffold(
        bottomNavigationBar: AppBottomNav(
          currentIndex: 1,
          onTap: (index) => goToTab(index, current: 1),
        ),
        body: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                AppColors.mint,
                Colors.white,
              ],
              stops: [0, 0.4],
            ),
          ),
          child: SafeArea(
            bottom: false,
            child: Obx(() {
              if (controller.isLoading.value && controller.items.isEmpty) {
                return const Center(
                  child: CircularProgressIndicator(
                    color: AppColors.primary,
                  ),
                );
              }

              if (controller.errorMessage.value != null &&
                  controller.items.isEmpty) {
                return Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        controller.errorMessage.value!,
                        style: const TextStyle(
                          color: AppColors.textSecondary,
                        ),
                      ),
                      TextButton(
                        onPressed: controller.load,
                        child: const Text('Coba lagi'),
                      ),
                    ],
                  ),
                );
              }

              final isArchive =
                  controller.tab.value == WishlistTab.archived;
              final pendingCount = controller.pendingCount;
              final focusPending = controller.focusPending;
              final list = controller.visible;
              final archived = controller.archivedItems;

              return RefreshIndicator(
                color: AppColors.primary,
                onRefresh: controller.load,
                child: Align(
                  alignment: Alignment.topCenter,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: _maxWidth),
                    child: ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                      children: [
                        AppPageHeader(
                          date: Formatter.longDate(DateTime.now()),
                          title: isArchive ? 'Arsip Wishlist' : 'Wishlist',
                          titleIcon: Icons.favorite_border,
                          actions: const [
                            NotificationBell(size: 40),
                            AccountMenuButton(size: 40),
                          ],
                        ),
                        const SizedBox(height: 12),
                        AnimatedSwitcher(
                          duration: const Duration(milliseconds: 220),
                          switchInCurve: Curves.easeOutCubic,
                          switchOutCurve: Curves.easeInCubic,
                          transitionBuilder: (child, animation) {
                            final slideAnimation = Tween<Offset>(
                              begin: const Offset(0, 0.02),
                              end: Offset.zero,
                            ).animate(animation);

                            return FadeTransition(
                              opacity: animation,
                              child: SlideTransition(
                                position: slideAnimation,
                                child: child,
                              ),
                            );
                          },
                          child: isArchive
                              ? _buildArchiveContent(context, archived)
                              : _buildActiveContent(
                                  context,
                                  list: list,
                                  pendingCount: pendingCount,
                                  focusPending: focusPending,
                                ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }),
          ),
        ),
      ),
    );
  }
}

/// Tombol tambah Wishlist.
class _AddCircleButton extends StatelessWidget {
  const _AddCircleButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: 'Tambah wishlist',
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: Container(
          width: 40,
          height: 40,
          decoration: const BoxDecoration(
            color: AppColors.primary,
            shape: BoxShape.circle,
          ),
          child: const Icon(
            Icons.add,
            size: 22,
            color: Colors.white,
          ),
        ),
      ),
    );
  }
}

/// Muncul saat daftar hanya menampilkan Wishlist yang masa tundanya selesai.
class _PendingFilterNotice extends StatelessWidget {
  const _PendingFilterNotice({
    required this.count,
    required this.onClear,
  });

  final int count;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 6, 6, 6),
      decoration: BoxDecoration(
        color: AppColors.errorBg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.errorBorder),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.hourglass_bottom,
            size: 16,
            color: AppColors.error,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'Menampilkan $count wishlist yang masa tundanya selesai',
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: AppColors.error,
              ),
            ),
          ),
          TextButton(
            onPressed: onClear,
            style: TextButton.styleFrom(
              foregroundColor: AppColors.error,
              padding: const EdgeInsets.symmetric(horizontal: 10),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: const Text(
              'Tampilkan semua',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Menjalankan [onLaunch] sekali setelah halaman pertama kali tampil.
class _LaunchHandler extends StatefulWidget {
  const _LaunchHandler({
    required this.child,
    required this.onLaunch,
  });

  final Widget child;
  final Future<void> Function(BuildContext context) onLaunch;

  @override
  State<_LaunchHandler> createState() => _LaunchHandlerState();
}

class _LaunchHandlerState extends State<_LaunchHandler> {
  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        widget.onLaunch(context);
      }
    });
  }

  @override
  Widget build(BuildContext context) => widget.child;
}