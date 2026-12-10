import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/formatter.dart';
import '../../../dashboard/presentation/widgets/dashboard_card.dart';

class WishlistSavingsCard extends StatelessWidget {
  const WishlistSavingsCard({
    super.key,
    required this.balance,
    required this.needMore,
  });

  final int balance;
  final int needMore;

  @override
  Widget build(BuildContext context) {
    final note = needMore > 0
        ? 'Kamu masih perlu menambah ${Formatter.rupiah(needMore, dot: true)} lagi untuk mencapai semua target wishlistmu.'
        : 'Saldo kamu sudah cukup untuk mencapai semua target wishlistmu.';

    return DashboardCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Saldo Tabungan Wishlist',
            style: TextStyle(fontSize: 14, color: AppColors.textPrimary),
          ),
          const SizedBox(height: 4),
          Text(
            Formatter.rupiah(balance, dot: true),
            style: const TextStyle(
              fontSize: 30,
              fontWeight: FontWeight.w800,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            note,
            style: const TextStyle(
              fontSize: 12,
              height: 1.4,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}