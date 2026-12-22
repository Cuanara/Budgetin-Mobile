import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../routes/app_routes.dart';
import '../controllers/notification_controller.dart';

class NotificationBell extends StatelessWidget {
  const NotificationBell({super.key, this.size = 36});

  final double size;

  @override
  Widget build(BuildContext context) {
    final c = Get.find<NotificationController>();

    return InkWell(
      onTap: () {
        if (Get.currentRoute != AppRoutes.notifications) {
          Get.toNamed(AppRoutes.notifications);
        }
      },
      customBorder: const CircleBorder(),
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