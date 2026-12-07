import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/formatter.dart';
import '../../../../routes/app_routes.dart';
import '../../domain/entities/app_notification.dart';
import '../controllers/notification_controller.dart';
import 'notification_kind_style.dart';

class NotificationBell extends StatelessWidget {
  const NotificationBell({super.key, this.size = 36});

  final double size;

  @override
  Widget build(BuildContext context) {
    final c = Get.find<NotificationController>();
    final width = math.min(300.0, MediaQuery.sizeOf(context).width - 32);

    return PopupMenuButton<String>(
      tooltip: 'Notifikasi',
      position: PopupMenuPosition.under,
      offset: const Offset(0, 8),
      color: Colors.white,
      surfaceTintColor: Colors.transparent,
      shadowColor: Colors.black26,
      elevation: 8,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      constraints: BoxConstraints(minWidth: width, maxWidth: width),
      itemBuilder: (_) => [
        PopupMenuItem<String>(
          enabled: false,
          padding: EdgeInsets.zero,
          child: _NotificationPopover(controller: c),
        ),
      ],
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white,
              border: Border.all(color: AppColors.inputBorder),
            ),
            child: const Icon(
              Icons.notifications_none,
              size: 20,
              color: AppColors.textPrimary,
            ),
          ),
          Obx(
            () => c.hasUnread
                ? Positioned(
                    top: size * 0.14,
                    right: size * 0.16,
                    child: Container(
                      width: 10,
                      height: 10,
                      decoration: BoxDecoration(
                        color: AppColors.success,
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 1.5),
                      ),
                    ),
                  )
                : const SizedBox.shrink(),
          ),
        ],
      ),
    );
  }
}

class _NotificationPopover extends StatelessWidget {
  const _NotificationPopover({required this.controller});

  final NotificationController controller;

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      // Popover hanya menampilkan 4 terbaru, sisanya ada di halaman penuh
      final items = controller.notifications.take(4).toList();
      final hasUnread = controller.hasUnread;

      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 12, 6),
            child: Row(
              children: [
                const Expanded(
                  child: Text(
                    'Notifikasi',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: AppColors.primary,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: hasUnread ? controller.markAllAsRead : null,
                  style: TextButton.styleFrom(
                    padding: EdgeInsets.zero,
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    foregroundColor: AppColors.primary,
                    disabledForegroundColor: AppColors.textSecondary,
                  ),
                  child: const Text(
                    'Tandai semua dibaca',
                    style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ),
          ),
          if (items.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 16, vertical: 24),
              child: Text(
                'Belum ada notifikasi.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
              ),
            )
          else
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 360),
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                child: Column(
                  children: [
                    for (final item in items)
                      _NotificationTile(
                        item: item,
                        onTap: () {
                          Navigator.of(context).pop(); // tutup popover dulu
                          controller.open(item);
                        },
                      ),
                  ],
                ),
              ),
            ),
          const Divider(height: 1, color: AppColors.inputBorder),
          TextButton(
            onPressed: () {
              Navigator.of(context).pop(); // tutup popover
              Get.toNamed(AppRoutes.notifications);
            },
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 12),
              foregroundColor: AppColors.primary,
            ),
            child: const Text(
              'Lihat semua notifikasi >',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800),
            ),
          ),
        ],
      );
    });
  }
}

class _NotificationTile extends StatelessWidget {
  const _NotificationTile({required this.item, required this.onTap});

  final AppNotification item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final style = item.kind.style;

    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Material(
        color: item.isRead ? Colors.transparent : AppColors.unreadBg,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: Container(
            padding: const EdgeInsets.all(10),
            decoration: item.isRead
                ? const BoxDecoration(
                    border: Border(
                      bottom: BorderSide(color: AppColors.inputBorder),
                    ),
                  )
                : null,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: style.bg,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(style.icon, size: 18, color: style.fg),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              item.title,
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w800,
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            Formatter.notificationTime(item.createdAt),
                            style: const TextStyle(
                              fontSize: 10,
                              color: AppColors.textSecondary,
                            ),
                          ),
                          if (!item.isRead) ...[
                            const SizedBox(width: 4),
                            Container(
                              width: 6,
                              height: 6,
                              decoration: const BoxDecoration(
                                color: AppColors.success,
                                shape: BoxShape.circle,
                              ),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        item.message,
                        style: const TextStyle(
                          fontSize: 11,
                          height: 1.4,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
