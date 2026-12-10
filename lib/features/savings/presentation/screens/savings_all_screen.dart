import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/formatter.dart';
import '../../../../shared/widgets/app_toast.dart';
import '../../../../shared/widgets/circle_back_button.dart';
import '../../../../shared/widgets/search_sort_bar.dart';
import '../../../notification/presentation/widgets/notification_bell.dart';
import '../../domain/entities/savings_target.dart';
import '../controllers/savings_controller.dart';
import '../widgets/savings_wishlist_item_card.dart';

enum _Filter { all, active, done }

enum _Sort { defaultOrder, progressHigh, progressLow, targetHigh, nameAz }

const _sortLabels = <_Sort, String>{
  _Sort.defaultOrder: 'Urutan awal',
  _Sort.progressHigh: 'Progres tertinggi',
  _Sort.progressLow: 'Progres terendah',
  _Sort.targetHigh: 'Target terbesar',
  _Sort.nameAz: 'Nama A-Z',
};

const _icons = <IconData>[
  Icons.shield_outlined,
  Icons.beach_access_outlined,
  Icons.laptop_mac_outlined,
  Icons.flag_outlined,
  Icons.savings_outlined,
];

class SavingsAllScreen extends StatefulWidget {
  const SavingsAllScreen({super.key});

  @override
  State<SavingsAllScreen> createState() => _SavingsAllScreenState();
}

class _SavingsAllScreenState extends State<SavingsAllScreen> {
  static const double _maxWidth = 480;

  final c = Get.find<SavingsController>();

  final _sortPortal = OverlayPortalController();
  final _sortLink = LayerLink();

  _Filter _filter = _Filter.all;
  _Sort _sort = _Sort.defaultOrder;
  String _query = '';

  Future<void> _openLink(SavingsTarget t) async {
    if (t.link == null) {
      AppToast.error('Wishlist ini belum punya link pembelian');
      return;
    }
    await Clipboard.setData(ClipboardData(text: t.link!));
    AppToast.success('Link pembelian disalin');
  }

  bool _matchFilter(SavingsTarget t) {
    switch (_filter) {
      case _Filter.all:
        return true;
      case _Filter.active:
        return !t.isFunded;
      case _Filter.done:
        return t.isFunded;
    }
  }

  List<SavingsTarget> _sorted(List<SavingsTarget> list) {
    final l = [...list];
    switch (_sort) {
      case _Sort.defaultOrder:
        break;
      case _Sort.progressHigh:
        l.sort((a, b) => b.progress.compareTo(a.progress));
      case _Sort.progressLow:
        l.sort((a, b) => a.progress.compareTo(b.progress));
      case _Sort.targetHigh:
        l.sort((a, b) => (b.target ?? 0).compareTo(a.target ?? 0));
      case _Sort.nameAz:
        l.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    }
    return l;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [AppColors.mint, Colors.white],
            stops: [0, 0.4],
          ),
        ),
        child: SafeArea(
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: _maxWidth),
              child: Obx(() {
                final goals = c.goals;
                final wishlist = c.wishlist;
                final q = _query.trim().toLowerCase();

                // Jumlah untuk chip
                final wlActive = wishlist.any((t) => !t.isFunded);
                final wlDone = wishlist.any((t) => t.isFunded);
                final allCount = goals.length + (wishlist.isEmpty ? 0 : 1);
                final activeCount =
                    goals.where((t) => !t.isFunded).length + (wlActive ? 1 : 0);
                final doneCount =
                    goals.where((t) => t.isFunded).length + (wlDone ? 1 : 0);

                // Daftar target setelah filter + cari + urutan
                final shown = _sorted(
                  goals
                      .where(_matchFilter)
                      .where((t) => q.isEmpty || t.name.toLowerCase().contains(q))
                      .toList(),
                );

                // Baris Wishlist
                final wlMatchFilter = _filter == _Filter.all ||
                    (_filter == _Filter.active && wlActive) ||
                    (_filter == _Filter.done && wlDone);
                final wlMatchQuery = q.isEmpty ||
                    'wishlist'.contains(q) ||
                    wishlist.any((t) => t.name.toLowerCase().contains(q));
                final showWishlist =
                    wishlist.isNotEmpty && wlMatchFilter && wlMatchQuery;

                final rows = <Widget>[];
                for (var i = 0; i < shown.length; i++) {
                  rows.add(
                    _GoalRow(target: shown[i], icon: _icons[i % _icons.length]),
                  );
                  if (i == 0 && showWishlist) {
                    rows.add(_wishlistRow(context, wishlist));
                  }
                }
                if (shown.isEmpty && showWishlist) {
                  rows.add(_wishlistRow(context, wishlist));
                }

                return RefreshIndicator(
                  color: AppColors.primary,
                  onRefresh: c.load,
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                    children: [
                      Row(
                        children: [
                          const CircleBackButton(),
                          const SizedBox(width: 12),
                          const Expanded(
                            child: Text(
                              'Target Tabungan',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.w800,
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ),
                          const NotificationBell(size: 40),
                        ],
                      ),
                      const SizedBox(height: 16),
                      _TotalCard(total: c.totalSaved, activeCount: c.activeCount),
                      const SizedBox(height: 16),
                      _searchRow(),
                      const SizedBox(height: 12),
                      SizedBox(
                        height: 36,
                        child: ListView(
                          scrollDirection: Axis.horizontal,
                          children: [
                            _Chip(
                              label: 'Semua ($allCount)',
                              selected: _filter == _Filter.all,
                              onTap: () => setState(() => _filter = _Filter.all),
                            ),
                            const SizedBox(width: 8),
                            _Chip(
                              label: 'Aktif ($activeCount)',
                              selected: _filter == _Filter.active,
                              onTap: () =>
                                  setState(() => _filter = _Filter.active),
                            ),
                            const SizedBox(width: 8),
                            _Chip(
                              label: 'Tercapai ($doneCount)',
                              selected: _filter == _Filter.done,
                              onTap: () => setState(() => _filter = _Filter.done),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                      Container(
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: const [
                            BoxShadow(
                              color: Color(0x0F000000),
                              blurRadius: 10,
                              offset: Offset(0, 2),
                            ),
                          ],
                        ),
                        child: rows.isEmpty
                            ? const Padding(
                                padding: EdgeInsets.symmetric(vertical: 32),
                                child: Center(
                                  child: Text(
                                    'Target tidak ditemukan.',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                ),
                              )
                            : Column(
                                children: [
                                  for (var i = 0; i < rows.length; i++) ...[
                                    if (i > 0)
                                      const Divider(
                                        height: 1,
                                        color: AppColors.inputBorder,
                                      ),
                                    rows[i],
                                  ],
                                ],
                              ),
                      ),
                    ],
                  ),
                );
              }),
            ),
          ),
        ),
      ),
    );
  }

  Widget _wishlistRow(BuildContext context, List<SavingsTarget> wishlist) {
    return _WishlistDropdown(
      key: const ValueKey('wishlist-dropdown'),
      items: wishlist.toList(),
      onOpenLink: _openLink,
    );
  }

  /// Search bar + menu urutkan (overlay, tampil di bawah tombol urutkan).
  Widget _searchRow() {
    return CompositedTransformTarget(
      link: _sortLink,
      child: OverlayPortal(
        controller: _sortPortal,
        overlayChildBuilder: (_) => _buildSortOverlay(),
        child: SearchSortBar(
          hintText: 'Cari target...',
          onSearch: (v) => setState(() => _query = v),
          onSort: _sortPortal.toggle,
          height: 46,
        ),
      ),
    );
  }

  Widget _buildSortOverlay() {
    return Stack(
      children: [
        // Tap di luar menu = tutup.
        Positioned.fill(
          child: GestureDetector(
            behavior: HitTestBehavior.translucent,
            onTap: _sortPortal.hide,
          ),
        ),
        CompositedTransformFollower(
          link: _sortLink,
          targetAnchor: Alignment.bottomRight,
          followerAnchor: Alignment.topRight,
          offset: const Offset(0, 8),
          showWhenUnlinked: false,
          child: Align(
            alignment: Alignment.topRight,
            child: Material(
              color: Colors.white,
              elevation: 8,
              shadowColor: const Color(0x33000000),
              borderRadius: BorderRadius.circular(16),
              child: Container(
                width: 220,
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.inputBorder),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (final entry in _sortLabels.entries)
                      _SortOption(
                        label: entry.value,
                        selected: _sort == entry.key,
                        onTap: () {
                          _sortPortal.hide();
                          setState(() => _sort = entry.key);
                        },
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Opsi menu urutkan: teks rata kiri, item terpilih berlatar hijau.
class _SortOption extends StatelessWidget {
  const _SortOption({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AppColors.unreadBg : Colors.transparent,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          width: double.infinity,
          alignment: Alignment.centerLeft,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: selected ? FontWeight.w800 : FontWeight.w500,
              color: AppColors.textPrimary,
            ),
          ),
        ),
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        alignment: Alignment.center,
        padding: const EdgeInsets.symmetric(horizontal: 18),
        decoration: BoxDecoration(
          color: selected ? AppColors.primary : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected ? AppColors.primary : AppColors.inputBorder,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: selected ? Colors.white : AppColors.textPrimary,
          ),
        ),
      ),
    );
  }
}

class _TotalCard extends StatelessWidget {
  const _TotalCard({required this.total, required this.activeCount});

  final int total;
  final int activeCount;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0F000000),
            blurRadius: 10,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Total tabungan',
            style: TextStyle(fontSize: 11, color: AppColors.textSecondary),
          ),
          const SizedBox(height: 4),
          Text(
            Formatter.rupiah(total, dot: true),
            style: const TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: AppColors.primarySoft,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              '$activeCount target aktif',
              style: const TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w700,
                color: AppColors.primary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _IconBox extends StatelessWidget {
  const _IconBox(this.icon);

  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 34,
      height: 34,
      decoration: BoxDecoration(
        color: AppColors.primarySoft,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Icon(icon, size: 18, color: AppColors.primary),
    );
  }
}

class _GoalRow extends StatelessWidget {
  const _GoalRow({required this.target, required this.icon});

  final SavingsTarget target;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _IconBox(icon),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        target.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                    if (target.hasTarget)
                      Text(
                        '${target.percent}%',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textPrimary,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  target.hasTarget
                      ? '${Formatter.rupiah(target.saved, dot: true)} dari ${Formatter.rupiah(target.target!, dot: true)}'
                      : '${Formatter.rupiah(target.saved, dot: true)} terkumpul',
                  style: const TextStyle(
                    fontSize: 10,
                    color: AppColors.textSecondary,
                  ),
                ),
                if (target.hasTarget) ...[
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: LinearProgressIndicator(
                      value: target.progress,
                      minHeight: 6,
                      backgroundColor: AppColors.primarySoft,
                      valueColor:
                          const AlwaysStoppedAnimation(AppColors.success),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Dropdown wishlist yang terbuka langsung di dalam daftar
/// (sama seperti di halaman Tabungan), bukan dialog.
class _WishlistDropdown extends StatefulWidget {
  const _WishlistDropdown({
    super.key,
    required this.items,
    required this.onOpenLink,
  });

  final List<SavingsTarget> items;
  final ValueChanged<SavingsTarget> onOpenLink;

  @override
  State<_WishlistDropdown> createState() => _WishlistDropdownState();
}

class _WishlistDropdownState extends State<_WishlistDropdown> {
  // Tertutup saat pertama kali ditampilkan.
  bool _isExpanded = false;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InkWell(
            onTap: () => setState(() => _isExpanded = !_isExpanded),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  const _IconBox(Icons.favorite_border),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Text(
                      'Wishlist',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                  Text(
                    '${widget.items.length}',
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Icon(
                    _isExpanded
                        ? Icons.keyboard_arrow_up_rounded
                        : Icons.keyboard_arrow_down_rounded,
                    size: 20,
                    color: AppColors.textPrimary,
                  ),
                ],
              ),
            ),
          ),
          AnimatedSize(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeInOut,
            alignment: Alignment.topCenter,
            child: _isExpanded
                ? Padding(
                    padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (var i = 0; i < widget.items.length; i++)
                          Padding(
                            padding: EdgeInsets.only(
                              bottom: i == widget.items.length - 1 ? 0 : 8,
                            ),
                            child: SizedBox(
                              width: double.infinity,
                              child: SavingsWishlistItemCard(
                                item: widget.items[i],
                                onOpenLink: () =>
                                    widget.onOpenLink(widget.items[i]),
                              ),
                            ),
                          ),
                      ],
                    ),
                  )
                : const SizedBox.shrink(),
          ),
        ],
      ),
    );
  }
}