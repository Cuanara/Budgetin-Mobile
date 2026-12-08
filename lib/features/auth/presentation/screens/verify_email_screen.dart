import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../routes/app_routes.dart';
import '../../../../shared/widgets/primary_button.dart';
import '../../../../shared/widgets/v_gap.dart';
import '../controllers/verify_email_controller.dart';
import '../widgets/auth_layout.dart';
import '../widgets/otp_input.dart';

class VerifyEmailScreen extends StatefulWidget {
  const VerifyEmailScreen({super.key});

  @override
  State<VerifyEmailScreen> createState() => _VerifyEmailScreenState();
}

class _VerifyEmailScreenState extends State<VerifyEmailScreen> {
  static const int _otpLength = 6;

  final _c = Get.find<VerifyEmailController>();
  final _otpC = TextEditingController();

  @override
  void dispose() {
    _otpC.dispose();
    super.dispose();
  }

  String _formatTime(int total) {
    final m = (total ~/ 60).toString().padLeft(2, '0');
    final s = (total % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  void _onVerify() => _c.verify(_otpC.text);

  Future<void> _onResend() async {
    await _c.resend();
    _otpC.clear();
  }

  @override
  Widget build(BuildContext context) {
    return AuthLayout(
      footer: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text(
            'Periksa folder Spam atau Promosi kalau belum masuk.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 11, color: AppColors.textSecondary),
          ),
          const VGap(4),
          TextButton(
            onPressed: () => Get.offNamed(AppRoutes.register),
            style: TextButton.styleFrom(
              padding: EdgeInsets.zero,
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              foregroundColor: AppColors.primary,
            ),
            child: const Text(
              'Ganti email',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
      child: Obx(() {
        final error = _c.errorMessage.value;
        final remaining = _c.secondsLeft.value;
        final email = _c.email;

        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: AppColors.inputFill,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Icon(
                  Icons.mark_email_unread_outlined,
                  size: 26,
                  color: AppColors.primary,
                ),
              ),
            ),
            const VGap(16),
            const Text(
              'Cek email kamu',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
              ),
            ),
            const VGap(8),
            Text.rich(
              TextSpan(
                style: const TextStyle(
                  fontSize: 12,
                  height: 1.5,
                  color: AppColors.textSecondary,
                ),
                children: [
                  const TextSpan(text: 'Kami udah kirim kode 6 digit ke '),
                  TextSpan(
                    text: email.isEmpty ? 'emailmu' : email,
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const TextSpan(text: '. Masukin di bawah buat lanjut.'),
                ],
              ),
              textAlign: TextAlign.center,
            ),
            const VGap(24),
            OtpInput(
              controller: _otpC,
              length: _otpLength,
              hasError: error != null,
              onChanged: (_) {
                if (_c.errorMessage.value != null) {
                  _c.errorMessage.value = null;
                }
              },
              onCompleted: (_) => _onVerify(),
            ),
            if (error != null) ...[
              const VGap(8),
              Text(
                error,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 11, color: AppColors.error),
              ),
            ],
            const VGap(20),
            PrimaryButton(
              label: 'Verifikasi',
              isLoading: _c.isLoading.value,
              onPressed: _onVerify,
            ),
            const VGap(16),
            Text.rich(
              TextSpan(
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.textSecondary,
                ),
                children: [
                  const TextSpan(text: 'Belum dapet kode? '),
                  if (remaining > 0) ...[
                    const TextSpan(text: 'Kirim ulang dalam '),
                    TextSpan(
                      text: _formatTime(remaining),
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ],
                ],
              ),
              textAlign: TextAlign.center,
            ),
            const VGap(8),
            Center(
              child: TextButton(
                onPressed: _c.canResend ? _onResend : null,
                style: TextButton.styleFrom(
                  padding: EdgeInsets.zero,
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  foregroundColor: AppColors.primary,
                  disabledForegroundColor: AppColors.textSecondary,
                ),
                child: Text(
                  _c.isResending.value ? 'Mengirim...' : 'Kirim ulang',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
          ],
        );
      }),
    );
  }
}