import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/formatter.dart';
import '../../../../shared/widgets/secondary_button.dart';
import '../../../../shared/widgets/v_gap.dart';
import '../../../dashboard/presentation/widgets/dashboard_card.dart';
import 'danger_outlined_button.dart';
import 'wishlist_badge.dart';

/// Data yang dibutuhkan halaman detail (tidak bergantung pada entity lain).
class WishlistDetailData {
  const WishlistDetailData({
    required this.name,
    required this.addedAt,
    required this.price,
    required this.saved,
    required this.delayTotalDays,
    required this.delayRemainingDays,
    required this.buyableFrom,
  });

  final String name;
  final DateTime addedAt;
  final int price;
  final int saved;
  final int delayTotalDays;
  final int delayRemainingDays;
  final DateTime buyableFrom;

  double get progress =>
      price <= 0 ? 0 : math.min(1.0, math.max(0.0, saved / price));
  int get percent => (progress * 100).round();
  int get shortfall => math.max(0, price - saved);
  bool get isEnough => saved >= price;
  bool get delayDone => delayRemainingDays <= 0;
}

class WishlistDetailBody extends StatelessWidget {
  const WishlistDetailBody({
    super.key,
    required this.data,
    this.onArchive,
    this.onDelete,
  });

  final WishlistDetailData data;
  final VoidCallback? onArchive;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _SavingsCard(data: data),
        const VGap(12),
        if (data.delayTotalDays > 0) ...[
          _DelayCard(data: data),
          const VGap(12),
        ],
        _BalanceCheckCard(data: data),
        if (onArchive != null || onDelete != null) ...[
          const VGap(16),
          Row(
            children: [
              if (onArchive != null)
                Expanded(
                  child: SecondaryButton(label: 'Arsipkan', onPressed: onArchive),
                ),
              if (onArchive != null && onDelete != null)
                const SizedBox(width: 12),
              if (onDelete != null)
                Expanded(
                  child: DangerOutlinedButton(label: 'Hapus', onPressed: onDelete),
                ),
            ],
          ),
        ],
      ],
    );
  }
}

class _SavingsCard extends StatelessWidget {
  const _SavingsCard({required this.data});

  final WishlistDetailData data;

  @override
  Widget build(BuildContext context) {
    return DashboardCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            data.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            'Ditambahkan ${Formatter.shortDate(data.addedAt)}',
            style: const TextStyle(
              fontSize: 9,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 7),
          Text(
            Formatter.rupiah(data.price, dot: true),
            style: const TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(child: _ProgressBar(value: data.progress)),
              const SizedBox(width: 8),
              Text(
                '${data.percent}%',
                style: const TextStyle(
                  fontSize: 9,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'Saldo Tabungan: ${Formatter.rupiah(data.saved, dot: true)}',
            style: const TextStyle(
              fontSize: 8,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

class _DelayCard extends StatelessWidget {
  const _DelayCard({required this.data});

  final WishlistDetailData data;

  @override
  Widget build(BuildContext context) {
    final total = data.delayTotalDays;
    final segments = math.min(14, math.max(1, total)).toInt();
    final elapsed =
        (total - data.delayRemainingDays).clamp(0, total).toInt();
    final filled = data.delayDone
        ? segments
        : ((elapsed / total) * segments)
            .floor()
            .clamp(0, segments)
            .toInt();

    return DashboardCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Masa Tunda',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              WishlistBadge(
                label: data.delayDone ? 'Berakhir' : '$total Hari',
                tone: data.delayDone
                    ? WishlistBadgeTone.success
                    : WishlistBadgeTone.warning,
              ),
            ],
          ),
          const SizedBox(height: 9),
          Row(
            children: [
              for (var i = 0; i < segments; i++) ...[
                if (i > 0) const SizedBox(width: 4),
                Expanded(
                  child: Container(
                    height: 5,
                    decoration: BoxDecoration(
                      color: i < filled
                          ? AppColors.success
                          : AppColors.chartInactive,
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 9),
          Text.rich(
            TextSpan(
              style: const TextStyle(
                fontSize: 9,
                color: AppColors.textPrimary,
              ),
              children: data.delayDone
                  ? const [
                      TextSpan(
                        text: 'Masa tunda berakhir. ',
                        style: TextStyle(fontWeight: FontWeight.w800),
                      ),
                      TextSpan(text: 'Wishlist sudah siap dipertimbangkan.'),
                    ]
                  : [
                      TextSpan(
                        text: 'Sisa ${data.delayRemainingDays} hari. ',
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                      TextSpan(
                        text:
                            'Berakhir pada ${Formatter.shortDate(data.buyableFrom)}.',
                      ),
                    ],
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Masa tunda membantu memastikan barang ini memang kamu butuhkan, bukan keputusan impulsif.',
            style: TextStyle(
              fontSize: 8,
              height: 1.35,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

class _BalanceCheckCard extends StatelessWidget {
  const _BalanceCheckCard({required this.data});

  final WishlistDetailData data;

  @override
  Widget build(BuildContext context) {
    final remaining = data.isEnough
        ? data.saved - data.price
        : data.shortfall;

    return DashboardCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Cek kecukupan saldo',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              WishlistBadge(
                label: data.isEnough ? 'Sudah Cukup' : 'Belum cukup',
                tone: data.isEnough
                    ? WishlistBadgeTone.success
                    : WishlistBadgeTone.danger,
              ),
            ],
          ),
          const SizedBox(height: 10),
          _AmountRow(
            label: 'Harga barang',
            value: Formatter.rupiah(data.price, dot: true),
          ),
          const SizedBox(height: 6),
          _AmountRow(
            label: 'Dana terkumpul',
            value: Formatter.rupiah(data.saved, dot: true),
          ),
          const SizedBox(height: 6),
          _AmountRow(
            label: data.isEnough ? 'Sisa Saldo' : 'Kekurangan',
            value: Formatter.rupiah(remaining, dot: true),
          ),
        ],
      ),
    );
  }
}

class _AmountRow extends StatelessWidget {
  const _AmountRow({
    required this.label,
    required this.value,
  });

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 9,
              color: AppColors.textSecondary,
            ),
          ),
        ),
        Text(
          value,
          textAlign: TextAlign.right,
          style: const TextStyle(
            fontSize: 9,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
      ],
    );
  }
}

/// Batang progres buatan sendiri supaya tampilannya sama di semua versi Flutter.
class _ProgressBar extends StatelessWidget {
  const _ProgressBar({required this.value});

  final double value;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(4),
      child: SizedBox(
        height: 8,
        child: Stack(
          fit: StackFit.expand,
          children: [
            const ColoredBox(color: AppColors.chartInactive),
            FractionallySizedBox(
              alignment: Alignment.centerLeft,
              widthFactor: value,
              child: const ColoredBox(color: AppColors.success),
            ),
          ],
        ),
      ),
    );
  }
}