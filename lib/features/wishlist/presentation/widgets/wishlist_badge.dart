import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';

enum WishlistBadgeTone { warning, danger, success }

class WishlistBadge extends StatelessWidget {
  const WishlistBadge({
    super.key,
    required this.label,
    this.tone = WishlistBadgeTone.success,
  });

  final String label;
  final WishlistBadgeTone tone;

  @override
  Widget build(BuildContext context) {
    final (bg, fg) = switch (tone) {
      WishlistBadgeTone.warning => (const Color(0xFFFFEBBD), const Color(0xFF8A5A00)),
      WishlistBadgeTone.danger => (AppColors.errorBg, AppColors.error),
      WishlistBadgeTone.success => (AppColors.primarySoft, AppColors.primary),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: fg),
      ),
    );
  }
}