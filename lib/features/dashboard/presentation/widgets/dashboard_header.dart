import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../shared/widgets/brand_logo.dart';
import '../../../notification/presentation/widgets/notification_bell.dart';
import '../../../profile/presentation/widgets/account_menu_button.dart';

class DashboardHeader extends StatelessWidget {
  const DashboardHeader({super.key, required this.date});

  final String date;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Baris atas: logo Budgetin + bel + avatar
        const Row(
          children: [
            Expanded(
              child: Align(
                alignment: Alignment.centerLeft,
                child: BrandLogo(),
              ),
            ),
            NotificationBell(size: 40),
            SizedBox(width: 8),
            AccountMenuButton(size: 40),
          ],
        ),
        const SizedBox(height: 16),

        // Tanggal + Beranda (di bawah logo)
        Text(
          date,
          style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
        ),
        const SizedBox(height: 12),
        const Row(
          children: [
            Icon(Icons.home_outlined, size: 22, color: AppColors.textPrimary),
            SizedBox(width: 6),
            Text(
              'Dashboard',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
              ),
            ),
          ],
        ),
      ],
    );
  }
}