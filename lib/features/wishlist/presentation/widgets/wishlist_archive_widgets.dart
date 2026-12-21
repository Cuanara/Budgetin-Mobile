import 'package:budgetin_mobile/features/dashboard/presentation/widgets/dashboard_card.dart';
import 'package:flutter/material.dart';

import 'restore_wishlist_dialog.dart';

class ArchivedWishlistItem {
  const ArchivedWishlistItem({
    required this.id,
    required this.name,
    required this.price,
    required this.reason,
    required this.archivedAt,
    required this.delayDays,
    this.isNew = false,
  });

  final String id;
  final String name;
  final int price;
  final String reason;
  final DateTime archivedAt;
  final int delayDays;
  final bool isNew;
}

class WishlistArchiveAddButton extends StatelessWidget {
  const WishlistArchiveAddButton({super.key, required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Tambah wishlist',
      child: SizedBox(
        width: 42,
        height: 42,
        child: Material(
          color: const Color(0xFF164D39),
          shape: const CircleBorder(),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onPressed,
            child: const Icon(Icons.add, color: Colors.white, size: 24),
          ),
        ),
      ),
    );
  }
}

class WishlistTabSwitcher extends StatelessWidget {
  const WishlistTabSwitcher({
    super.key,
    required this.activeCount,
    required this.archivedCount,
    required this.showArchived,
    required this.onChanged,
  });

  final int activeCount;
  final int archivedCount;
  final bool showArchived;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(30),
        boxShadow: const [
          BoxShadow(
            color: Color(0x120B4B35),
            blurRadius: 12,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _WishlistTabButton(
            label: 'Aktif',
            count: activeCount,
            selected: !showArchived,
            onTap: () => onChanged(false),
          ),
          _WishlistTabButton(
            label: 'Arsip',
            count: archivedCount,
            selected: showArchived,
            onTap: () => onChanged(true),
          ),
        ],
      ),
    );
  }
}

class _WishlistTabButton extends StatelessWidget {
  const _WishlistTabButton({
    required this.label,
    required this.count,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final int count;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textColor = selected ? Colors.white : const Color(0xFF52665C);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(24),
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
          decoration: BoxDecoration(
            color: selected ? const Color(0xFF064D38) : Colors.transparent,
            borderRadius: BorderRadius.circular(24),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                style: TextStyle(
                  color: textColor,
                  fontSize: 12,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
              const SizedBox(width: 4),
              Text(
                '$count',
                style: TextStyle(
                  color: textColor,
                  fontSize: 12,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class WishlistArchiveList extends StatelessWidget {
  const WishlistArchiveList({
    super.key,
    required this.items,
    required this.onDelete,
    this.onRestore,
  });

  final List<ArchivedWishlistItem> items;
  final ValueChanged<ArchivedWishlistItem> onDelete;
  final void Function(ArchivedWishlistItem item, WishlistRestoreMode mode)?
      onRestore;

  @override
  Widget build(BuildContext context) {
    final total = items.fold<int>(0, (sum, item) => sum + item.price);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _WishlistArchiveSummary(total: total, itemCount: items.length),
        const SizedBox(height: 14),
        if (items.isEmpty)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
            ),
            child: const Text(
              'Belum ada wishlist yang diarsipkan.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Color(0xFF718078), fontSize: 13),
            ),
          )
        else
          ...items.map(
            (item) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: ArchivedWishlistCard(
                item: item,
                onDelete: () => onDelete(item),
                onRestore: onRestore == null
                    ? null
                    : (mode) => onRestore!(item, mode),
              ),
            ),
          ),
      ],
    );
  }
}

class _WishlistArchiveSummary extends StatelessWidget {
  const _WishlistArchiveSummary({required this.total, required this.itemCount});

  final int total;
  final int itemCount;

  @override
  Widget build(BuildContext context) {
    return DashboardCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Uang yang berhasil kamu tahan',
            style: TextStyle(
              color: Color(0xFF164D39),
              fontSize: 14,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            _formatArchiveRupiah(total),
            style: const TextStyle(
              color: Color(0xFF124C38),
              fontSize: 30,
              height: 1.1,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Dari $itemCount barang yang akhirnya tidak jadi dibeli. '
            'Belanja impulsif berhasil ditahan.',
            style: const TextStyle(
              color: Color(0xFF52665C),
              fontSize: 12,
              height: 1.45,
            ),
          ),
        ],
      ),
    );
  }
}

class ArchivedWishlistCard extends StatelessWidget {
  const ArchivedWishlistCard({
    super.key,
    required this.item,
    required this.onDelete,
    this.onRestore,
  });

  final ArchivedWishlistItem item;
  final VoidCallback onDelete;
  final ValueChanged<WishlistRestoreMode>? onRestore;

  Future<void> _handleRestoreTap(BuildContext context) async {
    final mode = item.reason.toLowerCase().contains('tabungan')
        ? WishlistRestoreMode.toSavings
        : WishlistRestoreMode.continueDelay;

    final confirmed = await showRestoreWishlistDialog(
      context,
      name: item.name,
      price: item.price,
      mode: mode,
    );

    if (confirmed == true && context.mounted) {
      onRestore?.call(mode);
    }
  }

  @override
  Widget build(BuildContext context) {
    final trimmedName = item.name.trim();
    final initial = trimmedName.isEmpty ? 'W' : trimmedName[0].toUpperCase();

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(19),
        boxShadow: const [
          BoxShadow(
            color: Color(0x100B4B35),
            blurRadius: 18,
            offset: Offset(0, 7),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 41,
                height: 41,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: const Color(0xFFDDF3E8),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Text(
                  initial,
                  style: const TextStyle(
                    color: Color(0xFF164D39),
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Color(0xFF172B22),
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      'Harga ${_formatArchiveRupiah(item.price)}',
                      style: const TextStyle(
                        color: Color(0xFF68766F),
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF2C9),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Text(
                  'Diarsipkan',
                  style: TextStyle(
                    color: Color(0xFF715500),
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          const Text(
            'Alasan',
            style: TextStyle(color: Color(0xFF68766F), fontSize: 11),
          ),
          const SizedBox(height: 4),
          Text(
            item.reason,
            style: const TextStyle(
              color: Color(0xFF172B22),
              fontSize: 11,
              fontWeight: FontWeight.w600,
              height: 1.35,
            ),
          ),
          const SizedBox(height: 13),
          const Text(
            'Diarsipkan',
            style: TextStyle(color: Color(0xFF68766F), fontSize: 11),
          ),
          const SizedBox(height: 4),
          Text(
            '${_formatArchiveDate(item.archivedAt)} · ${item.delayDays} hari',
            style: const TextStyle(
              color: Color(0xFF172B22),
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                flex: 3,
                child: SizedBox(
                  height: 40,
                  child: ElevatedButton(
                    onPressed: () => _handleRestoreTap(context),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF164D39),
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: const StadiumBorder(),
                      minimumSize: const Size(0, 40),
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                    ),
                    child: const Text(
                      'Kembalikan ke Wishlist',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: 2,
                child: SizedBox(
                  height: 40,
                  child: OutlinedButton(
                    onPressed: onDelete,
                    style: OutlinedButton.styleFrom(
                      backgroundColor: const Color(0xFFFFF5F5),
                      foregroundColor: const Color(0xFFD84A50),
                      side: const BorderSide(
                        color: Color(0xFFE9C8C9),
                        width: 1.5,
                      ),
                      shape: const StadiumBorder(),
                      minimumSize: const Size(0, 40),
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                    ),
                    child: const Text(
                      'Hapus',
                      maxLines: 1,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

String _formatArchiveRupiah(num value) {
  final roundedValue = value.round();
  final digits = roundedValue.abs().toString();
  final groups = <String>[];

  for (var end = digits.length; end > 0; end -= 3) {
    final start = end - 3 < 0 ? 0 : end - 3;
    groups.insert(0, digits.substring(start, end));
  }

  final sign = roundedValue < 0 ? '-' : '';
  return 'Rp $sign${groups.join('.')}';
}

String _formatArchiveDate(DateTime date) {
  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'Mei',
    'Jun',
    'Jul',
    'Agu',
    'Sep',
    'Okt',
    'Nov',
    'Des',
  ];

  return '${date.day} ${months[date.month - 1]} ${date.year}';
}