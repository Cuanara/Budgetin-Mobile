import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../routes/app_routes.dart';
import '../../../../shared/widgets/primary_button.dart';
import '../../../../shared/widgets/v_gap.dart';
import '../controllers/auth_controller.dart';
import '../widgets/auth_header.dart';
import '../widgets/auth_layout.dart';
import '../widgets/auth_link.dart';
import '../widgets/auth_text_field.dart';

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() =>
      _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final AuthController _controller = Get.find<AuthController>();
  final TextEditingController _emailController = TextEditingController();

  String? _error;

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  bool _isValidEmail(String value) {
    return RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(value);
  }

  Future<void> _onSubmit() async {
    final email = _emailController.text.trim();

    if (!_isValidEmail(email)) {
      setState(() {
        _error = 'Masukkan email yang valid.';
      });
      return;
    }

    setState(() {
      _error = null;
    });

    final error = await _controller.requestPasswordReset(email);

    if (!mounted) return;

    if (error != null) {
      setState(() {
        _error = error;
      });
      return;
    }

    Get.toNamed(
      AppRoutes.resetPassword,
      arguments: {'email': email},
    );
  }

  @override
  Widget build(BuildContext context) {
    return AuthLayout(
      topAligned: true,
      footer: Wrap(
        alignment: WrapAlignment.center,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          const Text(
            'Ingat password? ',
            style: TextStyle(
              fontSize: 14,
              color: AppColors.textSecondary,
            ),
          ),
          AuthLink(
            label: 'Masuk',
            onPressed: () => Get.offAllNamed(AppRoutes.login),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const AuthHeader(
            centered: false,
            title: 'Lupa password?',
            subtitle:
                'Masukkan email akunmu. Kami akan mengirim kode OTP untuk reset password.',
          ),
          const VGap(20),
          AuthTextField(
            label: 'Email',
            controller: _emailController,
            prefixIcon: Icons.mail_outline,
            keyboardType: TextInputType.emailAddress,
            errorText: _error,
          ),
          const VGap(20),
          Obx(
            () => PrimaryButton(
              label: 'Kirim kode OTP',
              isLoading: _controller.isForgotPasswordLoading.value,
              onPressed: _controller.isForgotPasswordLoading.value
                  ? null
                  : _onSubmit,
            ),
          ),
        ],
      ),
    );
  }
}