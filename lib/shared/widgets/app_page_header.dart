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
    this.showBackButton = false,
    this.backTrailing,
    this.onBack,
    this.titleMaxLines = 1,
  });

  final String date;
  final String title;
  final IconData titleIcon;

  /// Biasanya [NotificationBell] dan [AccountMenuButton].
  final List<Widget> actions;

  /// Kalau true, tampil tombol back kapsul putih dengan ikon panah kiri tanpa teks.
  final bool showBackButton;

  /// Widget tambahan di sisi kanan sejajar dengan tombol back (misal tombol aksi).
  final Widget? backTrailing;

  final VoidCallback? onBack;

  /// Jumlah baris maksimal untuk judul (judul panjang bisa dibuat 2 baris).
  final int titleMaxLines;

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
          crossAxisAlignment: titleMaxLines > 1
              ? CrossAxisAlignment.start
              : CrossAxisAlignment.center,
          children: [
            Padding(
              padding: EdgeInsets.only(top: titleMaxLines > 1 ? 5 : 0),
              child: Icon(titleIcon, size: 22, color: AppColors.textPrimary),
            ),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                title,
                maxLines: titleMaxLines,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 24,
                  height: titleMaxLines > 1 ? 1.15 : null,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
          ],
        ),
        if (showBackButton) ...[
          const SizedBox(height: 10),
          Row(
            children: [
              _CapsuleBackButton(onTap: onBack ?? Get.back),
              if (backTrailing != null) ...[
                const Spacer(),
                backTrailing!,
              ],
            ],
          ),
        ],
      ],
    );
  }
}

class _CapsuleBackButton extends StatelessWidget {
  const _CapsuleBackButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      elevation: 1.5,
      shadowColor: const Color(0x14000000),
      shape: const StadiumBorder(),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        customBorder: const StadiumBorder(),
        child: const SizedBox(
          width: 54,
          height: 34,
          child: Center(
            child: Icon(
              Icons.arrow_back,
              size: 18,
              color: AppColors.textPrimary,
            ),
          ),
        ),
      ),
    );
  }
}