import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../core/theme/app_colors.dart';
import '../controllers/wishlist_controller.dart';

const Map<WishlistSort, String> _sortLabels = {
  WishlistSort.smallestBudget: 'Budget Terkecil',
  WishlistSort.largestBudget: 'Budget Terbesar',
  WishlistSort.oldest: 'Terlama',
  WishlistSort.newest: 'Terbaru',
};

const Map<WishlistQuickFilter, String> _quickFilterLabels = {
  WishlistQuickFilter.delayPending: 'Masa Tunda Belum Selesai',
  WishlistQuickFilter.delayFinished: 'Masa Tunda Sudah Selesai',
  WishlistQuickFilter.achieved: 'Sudah Tercapai',
  WishlistQuickFilter.notAchieved: 'Belum Tercapai',
};

class WishlistSearchRow extends StatefulWidget {
  const WishlistSearchRow({super.key});

  @override
  State<WishlistSearchRow> createState() => _WishlistSearchRowState();
}

class _WishlistSearchRowState extends State<WishlistSearchRow> {
  final _filterOverlayController = OverlayPortalController();
  final _sortOverlayController = OverlayPortalController();

  final _filterLink = LayerLink();
  final _sortLink = LayerLink();

  void _toggleFilter() {
    _sortOverlayController.hide();
    _filterOverlayController.toggle();
  }

  void _toggleSort() {
    _filterOverlayController.hide();
    _sortOverlayController.toggle();
  }

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<WishlistController>();

    return Row(
      children: [
        Expanded(
          child: SizedBox(
            height: 44,
            child: TextField(
              key: const ValueKey('wishlist-search'),
              onChanged: (value) => controller.query.value = value,
              textAlignVertical: TextAlignVertical.center,
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.textPrimary,
              ),
              decoration: InputDecoration(
                hintText: 'Cari',
                hintStyle: const TextStyle(
                  fontSize: 13,
                  color: AppColors.textSecondary,
                ),
                prefixIcon: const Icon(
                  Icons.search,
                  size: 20,
                  color: AppColors.textSecondary,
                ),
                filled: true,
                fillColor: Colors.white,
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(horizontal: 12),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(24),
                  borderSide: const BorderSide(color: AppColors.inputBorder),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(24),
                  borderSide: const BorderSide(color: AppColors.primary),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),

        // Tombol Filter + menu overlay.
        CompositedTransformTarget(
          link: _filterLink,
          child: OverlayPortal(
            controller: _filterOverlayController,
            overlayChildBuilder: (_) => _buildFilterOverlay(controller),
            // Titik merah muncul saat ada filter yang aktif.
            child: Obx(
              () => _WishlistSearchAction(
                icon: Icons.filter_list,
                onTap: _toggleFilter,
                showDot: controller.quickFilter.value != null,
              ),
            ),
          ),
        ),

        const SizedBox(width: 8),

        // Tombol Urutkan + menu overlay.
        CompositedTransformTarget(
          link: _sortLink,
          child: OverlayPortal(
            controller: _sortOverlayController,
            overlayChildBuilder: (_) => _buildSortOverlay(controller),
            child: _WishlistSearchAction(
              icon: Icons.swap_vert,
              onTap: _toggleSort,
            ),
          ),
        ),
      ],
    );
  }

  /// Menu filter: gaya sama dengan menu urutkan.
  Widget _buildFilterOverlay(WishlistController controller) {
    return _buildMenuOverlay(
      link: _filterLink,
      overlayController: _filterOverlayController,
      width: 244,
      child: Obx(() {
        final selectedFilter = controller.quickFilter.value;

        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final entry in _quickFilterLabels.entries)
              _WishlistMenuOption(
                label: entry.value,
                selected: selectedFilter == entry.key,
                onTap: () {
                  // Tap pilihan yang sama lagi untuk menghapus filter.
                  final nextFilter =
                      selectedFilter == entry.key ? null : entry.key;

                  controller.setQuickFilter(nextFilter);
                  _filterOverlayController.hide();
                },
              ),
          ],
        );
      }),
    );
  }

  Widget _buildSortOverlay(WishlistController controller) {
    return _buildMenuOverlay(
      link: _sortLink,
      overlayController: _sortOverlayController,
      width: 220,
      child: Obx(
        () => Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final entry in _sortLabels.entries)
              _WishlistMenuOption(
                label: entry.value,
                selected: controller.sort.value == entry.key,
                onTap: () {
                  controller.setSort(entry.key);
                  _sortOverlayController.hide();
                },
              ),
          ],
        ),
      ),
    );
  }

  /// Kerangka menu overlay yang dipakai bersama oleh filter dan urutkan.
  Widget _buildMenuOverlay({
    required LayerLink link,
    required OverlayPortalController overlayController,
    required double width,
    required Widget child,
  }) {
    return Stack(
      children: [
        // Tap di luar menu = tutup.
        Positioned.fill(
          child: GestureDetector(
            behavior: HitTestBehavior.translucent,
            onTap: overlayController.hide,
          ),
        ),
        CompositedTransformFollower(
          link: link,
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
                width: width,
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.inputBorder),
                ),
                child: child,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _WishlistSearchAction extends StatelessWidget {
  const _WishlistSearchAction({
    required this.icon,
    required this.onTap,
    this.showDot = false,
  });

  final IconData icon;
  final VoidCallback onTap;
  final bool showDot;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(24),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: AppColors.primary,
              borderRadius: BorderRadius.circular(24),
            ),
            child: Icon(icon, size: 20, color: Colors.white),
          ),
          if (showDot)
            Positioned(
              top: 0,
              right: 0,
              child: Container(
                width: 11,
                height: 11,
                decoration: BoxDecoration(
                  color: AppColors.expense,
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 1.5),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Opsi menu (dipakai oleh filter dan urutkan):
/// teks rata kiri, item terpilih berlatar hijau.
class _WishlistMenuOption extends StatelessWidget {
  const _WishlistMenuOption({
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
            textAlign: TextAlign.left,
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