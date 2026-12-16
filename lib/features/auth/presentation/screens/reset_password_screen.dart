import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../routes/app_routes.dart';
import '../../../../shared/widgets/primary_button.dart';
import '../../../../shared/widgets/v_gap.dart';
import '../controllers/auth_controller.dart';
import '../widgets/auth_error_banner.dart';
import '../widgets/auth_header.dart';
import '../widgets/auth_layout.dart';
import '../widgets/auth_text_field.dart';

class ResetPasswordScreen extends StatefulWidget {
  const ResetPasswordScreen({super.key});

  @override
  State<ResetPasswordScreen> createState() => _ResetPasswordScreenState();
}

class _ResetPasswordScreenState extends State<ResetPasswordScreen> {
  final AuthController _controller = Get.find<AuthController>();

  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _otpController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _confirmPasswordController =
      TextEditingController();

  bool _otpFromPreviousPage = false;

  String? _emailError;
  String? _otpError;
  String? _passwordError;
  String? _confirmPasswordError;
  String? _apiError;

  @override
  void initState() {
    super.initState();

    final arguments = Get.arguments;

    if (arguments is Map) {
      _emailController.text = arguments['email']?.toString() ?? '';
      _otpController.text = arguments['otp']?.toString() ?? '';

      _otpFromPreviousPage =
          arguments['otpFromPreviousPage'] == true ||
          (_emailController.text.trim().isNotEmpty &&
              _otpController.text.trim().isNotEmpty);
    } else if (arguments is String) {
      _emailController.text = arguments;
    }
  }

  @override
  void dispose() {
    _emailController.dispose();
    _otpController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  bool _isValidEmail(String value) {
    return RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(value);
  }

  Future<void> _onSave() async {
    final email = _emailController.text.trim();
    final otp = _otpController.text.trim();
    final password = _passwordController.text;
    final confirmation = _confirmPasswordController.text;

    String? emailError;
    String? otpError;
    String? passwordError;
    String? confirmPasswordError;

    if (!_otpFromPreviousPage && !_isValidEmail(email)) {
      emailError = 'Masukkan email yang valid.';
    }

    if (!_otpFromPreviousPage && otp.isEmpty) {
      otpError = 'Masukkan kode OTP dari email.';
    }

    if (_otpFromPreviousPage &&
        (!_isValidEmail(email) || otp.length != 6)) {
      setState(() {
        _apiError =
            'Data OTP tidak lengkap. Kembali dan masukkan kode OTP lagi.';
      });
      return;
    }

    if (password.length < 8) {
      passwordError = 'Minimal 8 karakter.';
    } else if (!RegExp(r'[A-Za-z]').hasMatch(password) ||
        !RegExp(r'\d').hasMatch(password)) {
      passwordError = 'Gunakan kombinasi huruf dan angka.';
    }

    if (confirmation != password) {
      confirmPasswordError = 'Password tidak sama.';
    }

    setState(() {
      _emailError = emailError;
      _otpError = otpError;
      _passwordError = passwordError;
      _confirmPasswordError = confirmPasswordError;
      _apiError = null;
    });

    if (emailError != null ||
        otpError != null ||
        passwordError != null ||
        confirmPasswordError != null) {
      return;
    }

    final error = await _controller.submitPasswordReset(
      email: email,
      otp: otp,
      password: password,
      passwordConfirmation: confirmation,
    );

    if (!mounted) return;

    if (error != null) {
      setState(() => _apiError = error);
      return;
    }

    Get.offAllNamed(AppRoutes.passwordUpdated);
  }

  @override
  Widget build(BuildContext context) {
    return AuthLayout(
      topAligned: true,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AuthHeader(
            centered: false,
            title: 'Buat password baru',
            subtitle: _otpFromPreviousPage
                ? 'Buat password baru untuk akunmu.'
                : 'Masukkan OTP yang dikirim ke email, lalu buat password baru.',
          ),
          const VGap(20),

          if (_apiError != null) ...[
            AuthErrorBanner(message: _apiError!),
            const VGap(14),
          ],

          if (!_otpFromPreviousPage) ...[
            AuthTextField(
              label: 'Email',
              controller: _emailController,
              prefixIcon: Icons.mail_outline,
              keyboardType: TextInputType.emailAddress,
              errorText: _emailError,
            ),
            const VGap(14),
            AuthTextField(
              label: 'Kode OTP',
              controller: _otpController,
              prefixIcon: Icons.pin_outlined,
              keyboardType: TextInputType.number,
              errorText: _otpError,
            ),
            const VGap(14),
          ],

          AuthTextField(
            label: 'Password baru',
            controller: _passwordController,
            isPassword: true,
            prefixIcon: Icons.lock_outline,
            errorText: _passwordError,
          ),
          const VGap(14),
          AuthTextField(
            label: 'Ulangi password',
            controller: _confirmPasswordController,
            isPassword: true,
            prefixIcon: Icons.lock_outline,
            hintText: 'Ketik ulang password',
            errorText: _confirmPasswordError,
          ),
          const VGap(20),
          Obx(
            () => PrimaryButton(
              label: 'Simpan password',
              isLoading: _controller.isResetPasswordLoading.value,
              onPressed: _controller.isResetPasswordLoading.value
                  ? null
                  : _onSave,
            ),
          ),
        ],
      ),
    );
  }
}