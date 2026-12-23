import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../core/theme/app_colors.dart';

class AppToast {
  AppToast._();

  static const Color _darkGreen = AppColors.primary;

  /// Sukses / info / validasi form: tampil di atas navbar dengan warna hijau tua.
  static void success(String message) => _showBottomDarkGreen(
        message,
        icon: Icons.check_circle_outline,
      );

  /// Validasi form / peringatan non-server: tampil di atas navbar dengan warna hijau tua.
  static void info(String message) => _showBottomDarkGreen(
        message,
        icon: Icons.info_outline,
      );

  /// Server error / kegagalan sistem: tampil di atas dengan warna merah.
  static void error(String message) => _showTopRed(
        message,
        icon: Icons.error_outline,
      );

  static double _bottomMargin() {
    final ctx = Get.context ?? Get.overlayContext;
    if (ctx == null) {
      return kBottomNavigationBarHeight + 24;
    }

    final mediaQuery = MediaQuery.maybeOf(ctx);
    final safeBottom = mediaQuery?.viewPadding.bottom ?? 0;

    return kBottomNavigationBarHeight + safeBottom + 16;
  }

  static void _showBottomDarkGreen(
    String message, {
    required IconData icon,
  }) {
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
        backgroundColor: _darkGreen,
        snackPosition: SnackPosition.BOTTOM,
        margin: EdgeInsets.fromLTRB(16, 0, 16, _bottomMargin()),
        borderRadius: 14,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        duration: const Duration(seconds: 2),
        animationDuration: const Duration(milliseconds: 300),
        isDismissible: true,
        dismissDirection: DismissDirection.down,
      ),
    );
  }

  static void _showTopRed(
    String message, {
    required IconData icon,
  }) {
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
        backgroundColor: AppColors.error,
        snackPosition: SnackPosition.TOP,
        margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
        borderRadius: 14,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        duration: const Duration(seconds: 3),
        animationDuration: const Duration(milliseconds: 300),
        isDismissible: true,
        dismissDirection: DismissDirection.up,
      ),
    );
  }
}