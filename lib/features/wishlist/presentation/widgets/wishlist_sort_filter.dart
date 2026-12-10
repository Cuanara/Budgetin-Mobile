import 'package:flutter/material.dart';
import 'package:get/get_core/src/get_main.dart';
import 'package:get/get_instance/src/extension_instance.dart';
import 'package:get/get_state_manager/src/rx_flutter/rx_obx_widget.dart';

import '../../../../core/theme/app_colors.dart';
import '../controllers/wishlist_controller.dart';

// ---------------------------------------------------------------------------
// Urutkan dari (gambar 1)
// ---------------------------------------------------------------------------

const _sortLabels = <WishlistSort, String>{
  WishlistSort.smallestBudget: 'Budget Terkecil',
  WishlistSort.largestBudget: 'Budget Terbesar',
  WishlistSort.oldest: 'Terlama',
  WishlistSort.newest: 'Terbaru',
};

class WishlistSearchRow extends StatefulWidget {
  const WishlistSearchRow({super.key});

  @override
  State<WishlistSearchRow> createState() => _WishlistSearchRowState();
}

class _WishlistSearchRowState extends State<WishlistSearchRow> {
  final _overlayController = OverlayPortalController();
  final _sortLink = LayerLink();

  static const _sortLabels = <WishlistSort, String>{
    WishlistSort.smallestBudget: 'Budget Terkecil',
    WishlistSort.largestBudget: 'Budget Terbesar',
    WishlistSort.oldest: 'Terlama',
    WishlistSort.newest: 'Terbaru',
  };

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<WishlistController>();

    // Tidak ada lagi AnimatedSize di Column, jadi layout tidak berubah
    // saat menu sort dibuka.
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
        Obx(
          () => _WishlistSearchAction(
            icon: Icons.filter_list,
            showDot: controller.hasActiveFilter,
            onTap: () async {
              final result = await showWishlistFilterSheet(
                context,
                category: controller.filter.value,
                date: controller.dateFilter.value,
                range: controller.customRange.value,
              );

              if (!mounted || result == null) return;

              controller.applyFilter(
                category: result.category,
                date: result.date,
                range: result.range,
              );
            },
          ),
        ),
        const SizedBox(width: 8),

        // Tombol sort + overlay menu
        CompositedTransformTarget(
          link: _sortLink,
          child: OverlayPortal(
            controller: _overlayController,
            overlayChildBuilder: (context) => _buildSortOverlay(controller),
            child: _WishlistSearchAction(
              icon: Icons.swap_vert,
              onTap: _overlayController.toggle,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSortOverlay(WishlistController controller) {
    return Stack(
      children: [
        // Area transparan: tap di luar menu = tutup
        Positioned.fill(
          child: GestureDetector(
            behavior: HitTestBehavior.translucent,
            onTap: _overlayController.hide,
          ),
        ),
        CompositedTransformFollower(
          link: _sortLink,
          targetAnchor: Alignment.bottomRight,
          followerAnchor: Alignment.topRight,
          offset: const Offset(0, 8),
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
                child: Obx(
                  () => Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (final entry in _sortLabels.entries)
                        _WishlistSortOption(
                          label: entry.value,
                          selected: controller.sort.value == entry.key,
                          onTap: () {
                            controller.setSort(entry.key);
                            _overlayController.hide();
                          },
                        ),
                    ],
                  ),
                ),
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
            width: 52,
            height: 44,
            decoration: BoxDecoration(
              color: AppColors.primary,
              borderRadius: BorderRadius.circular(24),
            ),
            child: Icon(icon, size: 20, color: Colors.white),
          ),
          if (showDot)
            Positioned(
              top: -2,
              right: -2,
              child: Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(
                  color: AppColors.success,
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

class _WishlistSortOption extends StatelessWidget {
  const _WishlistSortOption({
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
          padding: const EdgeInsets.symmetric(
            horizontal: 12,
            vertical: 11,
          ),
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

// ---------------------------------------------------------------------------
// Filter (tanggal dibuat + kategori)
// ---------------------------------------------------------------------------

class WishlistFilterResult {
  const WishlistFilterResult({
    required this.category,
    required this.date,
    this.range,
  });

  final WishlistFilter category;
  final WishlistDateFilter date;
  final DateTimeRange? range;
}

const _dateLabels = <WishlistDateFilter, String>{
  WishlistDateFilter.all: 'Semua',
  WishlistDateFilter.today: 'Hari ini',
  WishlistDateFilter.last7: '7 hari terakhir',
  WishlistDateFilter.last30: '30 hari terakhir',
};

const _categoryLabels = <WishlistFilter, String>{
  WishlistFilter.all: 'Semua',
  WishlistFilter.goods: 'Barang',
  WishlistFilter.nonGoods: 'Non Barang',
};

Future<WishlistFilterResult?> showWishlistFilterSheet(
  BuildContext context, {
  required WishlistFilter category,
  required WishlistDateFilter date,
  DateTimeRange? range,
}) {
  return showModalBottomSheet<WishlistFilterResult>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (_) => _FilterSheet(category: category, date: date, range: range),
  );
}

class _FilterSheet extends StatefulWidget {
  const _FilterSheet({
    required this.category,
    required this.date,
    required this.range,
  });

  final WishlistFilter category;
  final WishlistDateFilter date;
  final DateTimeRange? range;

  @override
  State<_FilterSheet> createState() => _FilterSheetState();
}

class _FilterSheetState extends State<_FilterSheet> {
  late WishlistFilter _category = widget.category;
  late WishlistDateFilter _date = widget.date;
  late DateTimeRange? _range = widget.range;

  String _fmt(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';

  Future<void> _pickRange() async {
    final now = DateTime.now();
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime(now.year + 1),
      initialDateRange: _range,
      builder: (c, child) => Theme(
        data: Theme.of(c).copyWith(
          colorScheme: const ColorScheme.light(primary: AppColors.primary),
        ),
        child: child!,
      ),
    );
    if (picked == null) return;
    setState(() {
      _date = WishlistDateFilter.custom;
      _range = picked;
    });
  }

  @override
  Widget build(BuildContext context) {
    final customSelected = _date == WishlistDateFilter.custom && _range != null;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Filter wishlist',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 16),
            const _Label('Tanggal dibuat'),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final e in _dateLabels.entries)
                  _Chip(
                    label: e.value,
                    selected: _date == e.key,
                    onTap: () => setState(() {
                      _date = e.key;
                      _range = null;
                    }),
                  ),
                _Chip(
                  label: customSelected
                      ? '${_fmt(_range!.start)} - ${_fmt(_range!.end)}'
                      : 'Pilih tanggal',
                  selected: customSelected,
                  icon: Icons.calendar_today_outlined,
                  onTap: _pickRange,
                ),
              ],
            ),
            const SizedBox(height: 16),
            const _Label('Kategori'),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final e in _categoryLabels.entries)
                  _Chip(
                    label: e.value,
                    selected: _category == e.key,
                    onTap: () => setState(() => _category = e.key),
                  ),
              ],
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: SizedBox(
                    height: 44,
                    child: OutlinedButton(
                      onPressed: () => setState(() {
                        _category = WishlistFilter.all;
                        _date = WishlistDateFilter.all;
                        _range = null;
                      }),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.textPrimary,
                        side: const BorderSide(color: AppColors.inputBorder),
                        shape: const StadiumBorder(),
                      ),
                      child: const Text(
                        'Reset',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: SizedBox(
                    height: 44,
                    child: ElevatedButton(
                      onPressed: () => Navigator.of(context).pop(
                        WishlistFilterResult(
                          category: _category,
                          date: _date,
                          range: _range,
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: const StadiumBorder(),
                      ),
                      child: const Text(
                        'Terapkan',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Label extends StatelessWidget {
  const _Label(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: AppColors.textSecondary,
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
    this.icon,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final fg = selected ? Colors.white : AppColors.textPrimary;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
        decoration: BoxDecoration(
          color: selected ? AppColors.primary : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected ? AppColors.primary : AppColors.inputBorder,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 13, color: fg),
              const SizedBox(width: 6),
            ],
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: fg,
              ),
            ),
          ],
        ),
      ),
    );
  }
}