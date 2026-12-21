import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/formatter.dart';
import '../../domain/entities/wishlist.dart';

class WishlistCard extends StatelessWidget {
  const WishlistCard({super.key, required this.item, required this.onDetail});

  final Wishlist item;
  final VoidCallback onDetail;

  /// Chip status di kanan atas kartu. Null = tidak ada chip.
  ({String label, bool positive})? _status() {
    if (item.status == WishlistStatus.archived) {
      return (label: 'Diarsipkan', positive: false);
    }
    if (item.delayDays <= 0) return null;
    if (item.isFunded && item.delayDecided) {
      return (label: 'Siap Dibeli', positive: true);
    }
    if (item.isDelayOver) {
      return (label: 'Masa Tunda Selesai', positive: true);
    }
    return (
      label: 'Masa Tunda Sisa ${item.remainingDelayDays} Hari',
      positive: false,
    );
  }

  String _formatProgressPercent(double progress) {
    final percent = progress * 100;

    if (percent <= 0) return '0%';
    if (percent < 1) return '${percent.toStringAsFixed(2)}%';
    if (percent % 1 != 0) return '${percent.toStringAsFixed(1)}%';

    return '${percent.toStringAsFixed(0)}%';
  }

  @override
  Widget build(BuildContext context) {
    final status = _status();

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
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  item.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              if (status != null) ...[
                const SizedBox(width: 8),
                _StatusChip(label: status.label, positive: status.positive),
              ],
            ],
          ),
          const SizedBox(height: 6),
          Text(
            Formatter.rupiah(item.targetAmount, dot: true),
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(child: _ProgressBar(value: item.progress)),
              const SizedBox(width: 8),
              Text(
                _formatProgressPercent(item.progress),
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: AppColors.wishlistDetailShadow.withValues(alpha: 0.22),
                  blurRadius: 6,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: SizedBox(
              width: double.infinity,
              height: 46,
              child: OutlinedButton(
                onPressed: onDetail,
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.wishlistDetailText,
                  backgroundColor: AppColors.wishlistDetailFill,
                  side: const BorderSide(
                    color: AppColors.wishlistDetailBorder,
                    width: 1.8,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  padding: EdgeInsets.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: const Text(
                  'Lihat Detail',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.label, required this.positive});

  final String label;
  final bool positive;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: positive ? const Color(0xFFCDEBD9) : const Color(0xFFE6E9E7),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: positive ? AppColors.primary : AppColors.textSecondary,
        ),
      ),
    );
  }
}

/// Batang progres buatan sendiri supaya tampil sama di semua versi Flutter.
class _ProgressBar extends StatelessWidget {
  const _ProgressBar({required this.value});

  final double value;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(4),
      child: SizedBox(
        height: 7,
        child: Stack(
          fit: StackFit.expand,
          children: [
            const ColoredBox(color: AppColors.primarySoft),
            FractionallySizedBox(
              alignment: Alignment.centerLeft,
              widthFactor: value.clamp(0.0, 1.0).toDouble(),
              child: const ColoredBox(color: AppColors.primary),
            ),
          ],
        ),
      ),
    );
  }
}