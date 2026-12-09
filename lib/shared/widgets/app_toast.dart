import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../core/theme/app_colors.dart';

class AppToast {
  AppToast._();

  static void success(String message) => _show(
        message,
        bg: AppColors.success,
        icon: Icons.check_circle_outline,
      );

  static void error(String message) => _show(
        message,
        bg: AppColors.error,
        icon: Icons.error_outline,
      );

  static void _show(
    String message, {
    required Color bg,
    required IconData icon,
  }) {
    // Tutup toast sebelumnya supaya tidak menumpuk
    if (Get.isSnackbarOpen) Get.closeCurrentSnackbar();

    Get.showSnackbar(
      GetSnackBar(
        messageText: Text(
          message,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 13,
            fontWeight: FontWeight.w700,
          ),
        ),
        icon: Icon(icon, color: Colors.white, size: 22),
        backgroundColor: bg,
        snackPosition: SnackPosition.TOP,
        margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
        borderRadius: 14,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        duration: const Duration(seconds: 2),
        animationDuration: const Duration(milliseconds: 300),
        isDismissible: true,
        dismissDirection: DismissDirection.up,
      ),
    );
  }
}