import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../routes/app_routes.dart';
import '../../../../shared/widgets/primary_button.dart';
import '../../../../shared/widgets/v_gap.dart';
import '../controllers/auth_controller.dart';
import '../widgets/auth_layout.dart';
import '../widgets/otp_input.dart';

class ResetPasswordOtpScreen extends StatefulWidget {
  const ResetPasswordOtpScreen({super.key});

  @override
  State<ResetPasswordOtpScreen> createState() =>
      _ResetPasswordOtpScreenState();
}

class _ResetPasswordOtpScreenState extends State<ResetPasswordOtpScreen> {
  static const int _otpLength = 6;
  static const int _resendCooldown = 60;

  final AuthController _controller = Get.find<AuthController>();
  final TextEditingController _otpController = TextEditingController();

  late final String _email;

  Timer? _timer;
  int _secondsLeft = _resendCooldown;
  bool _isResending = false;
  bool _isContinuing = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _email = _readEmail(Get.arguments);
    _startCooldown();
  }

  String _readEmail(dynamic arguments) {
    if (arguments is String) {
      return arguments.trim();
    }

    if (arguments is Map) {
      return arguments['email']?.toString().trim() ?? '';
    }

    return '';
  }

  void _startCooldown() {
    _timer?.cancel();
    _secondsLeft = _resendCooldown;

    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }

      setState(() {
        if (_secondsLeft <= 1) {
          _secondsLeft = 0;
          timer.cancel();
        } else {
          _secondsLeft--;
        }
      });
    });
  }

  String _formatTime(int total) {
    final minutes = (total ~/ 60).toString().padLeft(2, '0');
    final seconds = (total % 60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  Future<void> _resendCode() async {
    if (_isResending || _secondsLeft > 0 || _email.isEmpty) return;

    setState(() {
      _isResending = true;
      _errorMessage = null;
    });

    final error = await _controller.requestPasswordReset(_email);

    if (!mounted) return;

    setState(() {
      _isResending = false;
    });

    if (error != null) {
      setState(() => _errorMessage = error);
      return;
    }

    _otpController.clear();
    _startCooldown();
  }

  Future<void> _continueToPassword() async {
    if (_isContinuing) return;

    if (_email.isEmpty) {
      setState(() {
        _errorMessage = 'Email tidak ditemukan. Ulangi proses lupa password.';
      });
      return;
    }

    final otp = _otpController.text.trim();

    if (otp.length != _otpLength) {
      setState(() {
        _errorMessage = 'Masukkan 6 digit kode OTP.';
      });
      return;
    }

    setState(() {
      _isContinuing = true;
      _errorMessage = null;
    });

    await Get.toNamed(
      AppRoutes.resetPassword,
      arguments: {
        'email': _email,
        'otp': otp,
        'otpFromPreviousPage': true,
      },
    );

    if (mounted) {
      setState(() => _isContinuing = false);
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _otpController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AuthLayout(
      footer: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text(
            'Periksa folder Spam atau Promosi jika email belum masuk.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 11,
              color: AppColors.textSecondary,
            ),
          ),
          const VGap(4),
          TextButton(
            onPressed: () => Get.offNamed(AppRoutes.forgotPassword),
            style: TextButton.styleFrom(
              padding: EdgeInsets.zero,
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              foregroundColor: AppColors.primary,
            ),
            child: const Text(
              'Ganti email',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
      child: Column(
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
            'Verifikasi kode OTP',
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
                const TextSpan(text: 'Masukkan kode yang dikirim ke '),
                TextSpan(
                  text: _email.isEmpty ? 'emailmu' : _email,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
                const TextSpan(text: '.'),
              ],
            ),
            textAlign: TextAlign.center,
          ),
          const VGap(24),
          OtpInput(
            controller: _otpController,
            length: _otpLength,
            hasError: _errorMessage != null,
            onChanged: (_) {
              if (_errorMessage != null) {
                setState(() => _errorMessage = null);
              }
            },
          ),
          if (_errorMessage != null) ...[
            const VGap(8),
            Text(
              _errorMessage!,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 11,
                color: AppColors.error,
              ),
            ),
          ],
          const VGap(20),
          PrimaryButton(
            label: 'Lanjutkan',
            isLoading: _isContinuing,
            onPressed: _continueToPassword,
          ),
          const VGap(16),
          Text(
            _secondsLeft > 0
                ? 'Kirim ulang dalam ${_formatTime(_secondsLeft)}'
                : 'Belum menerima kode?',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 12,
              color: AppColors.textSecondary,
            ),
          ),
          const VGap(8),
          Center(
            child: TextButton(
              onPressed:
                  _secondsLeft == 0 && !_isResending ? _resendCode : null,
              style: TextButton.styleFrom(
                padding: EdgeInsets.zero,
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                foregroundColor: AppColors.primary,
                disabledForegroundColor: AppColors.textSecondary,
              ),
              child: Text(
                _isResending ? 'Mengirim...' : 'Kirim ulang',
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}