import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/formatter.dart';
import '../../../../shared/widgets/app_bottom_nav.dart';
import '../../../../shared/widgets/app_page_header.dart';
import '../../../../shared/widgets/v_gap.dart';
import '../../../notification/presentation/widgets/notification_bell.dart';
import '../../../profile/presentation/widgets/account_menu_button.dart';
import '../widgets/delete_wishlist_dialog.dart';
import '../widgets/undo_toast.dart';
import '../widgets/wishlist_archive_widgets.dart';
import '../widgets/wishlist_detail_body.dart';

/// Sementara hanya untuk melihat tampilan dengan data contoh.
/// Belum memakai data dari WishlistController atau API.
class WishlistPreviewScreen extends StatefulWidget {
  const WishlistPreviewScreen({super.key});

  @override
  State<WishlistPreviewScreen> createState() => _WishlistPreviewScreenState();
}

class _WishlistPreviewScreenState extends State<WishlistPreviewScreen> {
  bool _showArchived = false;

  final WishlistDetailData _detail = WishlistDetailData(
    name: 'Tas ransel',
    addedAt: DateTime(2026, 11, 12),
    price: 600000,
    saved: 180000,
    delayTotalDays: 7,
    delayRemainingDays: 2,
    buyableFrom: DateTime(2026, 11, 19),
  );

  List<ArchivedWishlistItem> _archived = [
    ArchivedWishlistItem(
      id: '1',
      name: 'Headphone nirkabel',
      price: 3800000,
      reason: 'Masa tunda berakhir, tidak jadi dibeli',
      archivedAt: DateTime(2026, 11, 17),
      delayDays: 14,
      isNew: true,
    ),
    ArchivedWishlistItem(
      id: '2',
      name: 'Sepatu lari',
      price: 1250000,
      reason: 'Masa tunda berakhir, tidak jadi dibeli',
      archivedAt: DateTime(2026, 11, 3),
      delayDays: 7,
    ),
    ArchivedWishlistItem(
      id: '3',
      name: 'Keyboard mekanik',
      price: 850000,
      reason: 'Masa tunda berakhir, tidak jadi dibeli',
      archivedAt: DateTime(2026, 10, 21),
      delayDays: 7,
    ),
  ];

  Future<void> _confirmDelete(
    String name,
    int price, {
    String? archivedId,
  }) async {
    final ok = await showDeleteWishlistDialog(
      context,
      name: name,
      price: price,
    );

    if (ok != true || !mounted) return;

    if (archivedId != null) {
      setState(() {
        _archived = _archived
            .where((item) => item.id != archivedId)
            .toList();
      });
    }
  }

  void _onAddPressed() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Tombol tambah masih berupa preview.'),
      ),
    );
  }

  void _onArchiveDetailPressed(ArchivedWishlistItem item) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Detail ${item.name} belum dihubungkan pada preview.'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      bottomNavigationBar: AppBottomNav(
        currentIndex: 1,
        onTap: (_) {},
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
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                children: [
                  AppPageHeader(
                    date: Formatter.longDate(DateTime.now()),
                    title: _showArchived
                        ? 'Arsip Wishlist'
                        : 'Detail Wishlist',
                    titleIcon: Icons.favorite_border,
                    actions: const [
                      NotificationBell(size: 40),
                      AccountMenuButton(size: 40),
                    ],
                    backLabel: _showArchived
                        ? null
                        : 'Kembali ke Wishlist',
                    onBack: () {},
                  ),
                  const VGap(12),
                  Row(
                    children: [
                      WishlistArchiveAddButton(
                        onPressed: _onAddPressed,
                      ),
                      const Spacer(),
                      WishlistTabSwitcher(
                        activeCount: 2,
                        archivedCount: _archived.length,
                        showArchived: _showArchived,
                        onChanged: (value) {
                          setState(() => _showArchived = value);
                        },
                      ),
                    ],
                  ),
                  const VGap(12),
                  if (_showArchived)
                    WishlistArchiveList(
                      items: _archived,
                      onDetail: _onArchiveDetailPressed,
                      onDelete: (item) => _confirmDelete(
                        item.name,
                        item.price,
                        archivedId: item.id,
                      ),
                    )
                  else
                    WishlistDetailBody(
                      data: _detail,
                      onArchive: () => showUndoToast(
                        context,
                        message: '${_detail.name} diarsipkan',
                        onUndo: () {},
                      ),
                      onDelete: () => _confirmDelete(
                        _detail.name,
                        _detail.price,
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}