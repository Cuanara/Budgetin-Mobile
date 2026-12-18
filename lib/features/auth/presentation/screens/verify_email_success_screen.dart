import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../routes/app_routes.dart';
import '../../../../shared/widgets/animated_success_check.dart';
import '../../../../shared/widgets/primary_button.dart';
import '../../../../shared/widgets/v_gap.dart';
import '../widgets/auth_layout.dart';

class VerifyEmailSuccessScreen extends StatelessWidget {
  const VerifyEmailSuccessScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return AuthLayout(
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Center(
              child: AnimatedSuccessCheck(
                size: 72,
                color: AppColors.success,
                repeat: false,
              ),
            ),
            const VGap(20),
            const Text(
              'Verifikasi berhasil',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
              ),
            ),
            const VGap(8),
            const Text(
              'Akun kamu sudah terverifikasi dengan aman.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 11, color: AppColors.textSecondary),
            ),
            const VGap(20),
            PrimaryButton(
              label: 'Masuk',
              onPressed: () => Get.offAllNamed(AppRoutes.login),
            ),
          ],
        ),
      ),
    );
  }
}
