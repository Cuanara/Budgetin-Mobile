import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../domain/entities/app_notification.dart';

extension NotificationKindStyle on NotificationKind {
  ({IconData icon, Color bg, Color fg}) get style {
    const amberBg = Color(0xFFFBE9B7);
    const amberFg = Color(0xFFD99A1E);

    switch (this) {
      case NotificationKind.delayStarted:
        return (
          icon: Icons.hourglass_top,
          bg: AppColors.primarySoft,
          fg: AppColors.primary,
        );
      case NotificationKind.delayEnded:
        return (icon: Icons.schedule, bg: amberBg, fg: amberFg);
      case NotificationKind.dayBeforeReminder:
        return (
          icon: Icons.notifications_none,
          bg: AppColors.primarySoft,
          fg: AppColors.primary,
        );
      case NotificationKind.balanceEnough:
        return (
          icon: Icons.check_circle_outline,
          bg: AppColors.primarySoft,
          fg: AppColors.primary,
        );
      case NotificationKind.transactionSuccess:
        return (
          icon: Icons.swap_vert,
          bg: AppColors.primarySoft,
          fg: AppColors.primary,
        );
      case NotificationKind.budgetWarning:
        return (icon: Icons.warning_amber_rounded, bg: amberBg, fg: amberFg);
      case NotificationKind.budgetRollover:
        return (
          icon: Icons.account_balance_wallet_outlined,
          bg: AppColors.primarySoft,
          fg: AppColors.primary,
        );
    }
  }
}