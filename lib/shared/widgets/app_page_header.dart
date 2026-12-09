import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../core/theme/app_colors.dart';
import 'brand_logo.dart';

class AppPageHeader extends StatelessWidget {
  const AppPageHeader({
    super.key,
    required this.date,
    required this.title,
    required this.titleIcon,
    this.actions = const [],
    this.backLabel,
    this.onBack,
  });

  final String date;
  final String title;
  final IconData titleIcon;

  /// Biasanya [NotificationBell] dan [AccountMenuButton].
  final List<Widget> actions;

  /// Kalau diisi, tampil tautan "‹ label" di bawah judul.
  final String? backLabel;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Expanded(
              child: Align(alignment: Alignment.centerLeft, child: BrandLogo()),
            ),
            for (final a in actions) ...[const SizedBox(width: 8), a],
          ],
        ),
        const SizedBox(height: 16),
        Text(
          date,
          style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Icon(titleIcon, size: 22, color: AppColors.textPrimary),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
          ],
        ),
        if (backLabel != null) ...[
          const SizedBox(height: 6),
          InkWell(
            onTap: onBack ?? Get.back,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.chevron_left,
                  size: 16,
                  color: AppColors.textPrimary,
                ),
                Text(
                  backLabel!,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}