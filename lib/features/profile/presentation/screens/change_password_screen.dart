import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/formatter.dart';
import '../../../../shared/widgets/animated_success_check.dart';
import '../../../../shared/widgets/app_bottom_nav.dart';
import '../../../../shared/widgets/app_toast.dart';
import '../../../../shared/widgets/brand_logo.dart';
import '../../../../shared/widgets/v_gap.dart';
import '../../../notification/presentation/widgets/notification_bell.dart';
import '../controllers/profile_controller.dart';

class ChangePasswordScreen extends StatefulWidget {
  const ChangePasswordScreen({super.key});

  @override
  State<ChangePasswordScreen> createState() => _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends State<ChangePasswordScreen> {
  final _currentPasswordController = TextEditingController();
  final _newPasswordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  late final ProfileController _profileController;
  late final String _email;

  bool _obscureCurrentPassword = true;
  bool _obscureNewPassword = true;
  bool _obscureConfirmPassword = true;

  String? _currentPasswordError;
  String? _newPasswordError;
  String? _confirmPasswordError;

  String get _newPassword => _newPasswordController.text;

  bool get _hasMinimumLength => _newPassword.length >= 8;

  bool get _hasUpperAndLowerCase =>
      RegExp(r'[A-Z]').hasMatch(_newPassword) &&
      RegExp(r'[a-z]').hasMatch(_newPassword);

  bool get _hasNumberOrSymbol =>
      RegExp(r'\d').hasMatch(_newPassword) ||
      RegExp(r'[^A-Za-z0-9]').hasMatch(_newPassword);

  bool get _passwordMeetsRules =>
      _hasMinimumLength && _hasUpperAndLowerCase && _hasNumberOrSymbol;

  @override
  void initState() {
    super.initState();

    _profileController = Get.find<ProfileController>();

    final arguments = Get.arguments;
    if (arguments is Map && arguments['email'] != null) {
      _email = arguments['email'].toString();
    } else {
      _email = '';
    }
  }

  @override
  void dispose() {
    _currentPasswordController.dispose();
    _newPasswordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _showPasswordUpdatedDialog() async {
    if (!mounted) return;

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      barrierColor: Colors.black54,
      builder: (_) => const _PasswordUpdatedDialog(),
    );

    if (!mounted) return;

    // Tutup halaman Ubah Password dan kembali ke Profile
    // setelah dialog sukses menutup dirinya sendiri.
    Get.back<dynamic>(result: true);
  }

  Future<void> _onSave() async {
    final currentPassword = _currentPasswordController.text;
    final newPassword = _newPasswordController.text;
    final confirmation = _confirmPasswordController.text;

    setState(() {
      _currentPasswordError = currentPassword.isEmpty
          ? 'Masukkan password saat ini.'
          : null;

      _newPasswordError = !_passwordMeetsRules
          ? 'Password baru belum memenuhi semua ketentuan.'
          : null;

      _confirmPasswordError = confirmation.isEmpty
          ? 'Masukkan konfirmasi password.'
          : confirmation != newPassword
          ? 'Konfirmasi password tidak sama.'
          : null;
    });

    if (_currentPasswordError != null ||
        _newPasswordError != null ||
        _confirmPasswordError != null) {
      return;
    }

    try {
      final error = await _profileController.changePassword(
        currentPassword: currentPassword,
        newPassword: newPassword,
        passwordConfirmation: confirmation,
      );

      if (!mounted) return;

      if (error != null) {
        AppToast.error(error);
        return;
      }

      await _showPasswordUpdatedDialog();
    } catch (_) {
      if (!mounted) return;
      AppToast.error('Gagal mengubah password. Silakan coba lagi.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final strengthLabel = _newPassword.isEmpty
        ? 'Belum diisi'
        : _passwordMeetsRules
        ? 'Memenuhi'
        : 'Belum memenuhi';

    return Scaffold(
      bottomNavigationBar: AppBottomNav(
        currentIndex: -1,
        onTap: (index) {
          if (index == 0) {
            Get.back<dynamic>();
          }
        },
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [AppColors.mint, Colors.white],
            stops: [0, 0.48],
          ),
        ),
        child: SafeArea(
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                children: [
                  const Row(
                    children: [
                      BrandLogo(),
                      Spacer(),
                      NotificationBell(size: 40),
                    ],
                  ),
                  const VGap(20),
                  Text(
                    Formatter.longDate(DateTime.now()),
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 3),
                  const Row(
                    children: [
                      Icon(
                        Icons.person_outline,
                        size: 22,
                        color: AppColors.textPrimary,
                      ),
                      SizedBox(width: 6),
                      Text(
                        'Profile',
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ],
                  ),
                  const VGap(16),
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: _cardDecoration(),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Text(
                          'Perbarui Password Akun',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text.rich(
                          TextSpan(
                            style: const TextStyle(
                              fontSize: 14,
                              height: 1.45,
                              color: AppColors.textSecondary,
                            ),
                            children: [
                              const TextSpan(
                                text:
                                    'Masukkan password saat ini untuk '
                                    'memverifikasi akun ',
                              ),
                              TextSpan(
                                text: _email.isEmpty ? 'ini' : _email,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                              const TextSpan(
                                text: ' sebelum membuat password baru.',
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),
                        const Divider(color: AppColors.inputBorder),
                        const VGap(12),
                        _PasswordField(
                          label: 'Password Saat Ini',
                          hint: 'Masukkan password saat ini',
                          controller: _currentPasswordController,
                          obscureText: _obscureCurrentPassword,
                          errorText: _currentPasswordError,
                          onChanged: (value) {
                            if (value.isNotEmpty &&
                                _currentPasswordError != null) {
                              setState(() {
                                _currentPasswordError = null;
                              });
                            }
                          },
                          onToggleVisibility: () {
                            setState(() {
                              _obscureCurrentPassword =
                                  !_obscureCurrentPassword;
                            });
                          },
                        ),
                        const VGap(14),
                        _PasswordField(
                          label: 'Password Baru',
                          hint: 'Buat password baru',
                          controller: _newPasswordController,
                          obscureText: _obscureNewPassword,
                          errorText: _newPasswordError,
                          onChanged: (_) {
                            setState(() {
                              _newPasswordError = null;
                            });
                          },
                          onToggleVisibility: () {
                            setState(() {
                              _obscureNewPassword = !_obscureNewPassword;
                            });
                          },
                        ),
                        const SizedBox(height: 8),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              'Kekuatan password',
                              style: TextStyle(
                                fontSize: 12,
                                color: AppColors.textSecondary,
                              ),
                            ),
                            Text(
                              strengthLabel,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: _passwordMeetsRules
                                    ? AppColors.primary
                                    : AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        _PasswordRule(
                          text: 'Minimal 8 karakter',
                          isMet: _hasMinimumLength,
                        ),
                        _PasswordRule(
                          text: 'Huruf besar & huruf kecil',
                          isMet: _hasUpperAndLowerCase,
                        ),
                        _PasswordRule(
                          text: 'Mengandung angka atau simbol',
                          isMet: _hasNumberOrSymbol,
                        ),
                        const VGap(14),
                        _PasswordField(
                          label: 'Konfirmasi Password Baru',
                          hint: 'Ulangi password baru',
                          controller: _confirmPasswordController,
                          obscureText: _obscureConfirmPassword,
                          errorText: _confirmPasswordError,
                          onChanged: (_) {
                            if (_confirmPasswordError != null) {
                              setState(() {
                                _confirmPasswordError = null;
                              });
                            }
                          },
                          onToggleVisibility: () {
                            setState(() {
                              _obscureConfirmPassword =
                                  !_obscureConfirmPassword;
                            });
                          },
                        ),
                        const SizedBox(height: 18),
                        const Divider(color: AppColors.inputBorder),
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton(
                                onPressed: () => Get.back<dynamic>(),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: AppColors.textPrimary,
                                  textStyle: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                  ),
                                  side: const BorderSide(
                                    color: AppColors.inputBorder,
                                  ),
                                  shape: const StadiumBorder(),
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 13,
                                  ),
                                ),
                                child: const Text(
                                  'Batal',
                                  style: TextStyle(fontSize: 14),
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              flex: 2,
                              child: Obx(() {
                                final isSaving =
                                    _profileController.isChangingPassword.value;

                                return ElevatedButton(
                                  onPressed: isSaving ? null : _onSave,
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: AppColors.primary,
                                    foregroundColor: Colors.white,
                                    disabledBackgroundColor: AppColors.primary,
                                    disabledForegroundColor: Colors.white,
                                    textStyle: const TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w700,
                                    ),
                                    elevation: 0,
                                    shape: const StadiumBorder(),
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 13,
                                    ),
                                  ),
                                  child: isSaving
                                      ? const SizedBox(
                                          width: 18,
                                          height: 18,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                            color: Colors.white,
                                          ),
                                        )
                                      : const Text(
                                          'Simpan Password',
                                          style: TextStyle(
                                            fontSize: 14,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                );
                              }),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const VGap(16),
                  const _SecurityTipsCard(),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  BoxDecoration _cardDecoration() {
    return BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(22),
      boxShadow: const [
        BoxShadow(
          color: Color(0x16000000),
          blurRadius: 14,
          offset: Offset(0, 5),
        ),
      ],
    );
  }
}

class _PasswordUpdatedDialog extends StatefulWidget {
  const _PasswordUpdatedDialog();

  @override
  State<_PasswordUpdatedDialog> createState() => _PasswordUpdatedDialogState();
}

class _PasswordUpdatedDialogState extends State<_PasswordUpdatedDialog> {
  Timer? _dismissTimer;

  @override
  void initState() {
    super.initState();

    // Dialog tampil selama 3 detik, lalu tertutup otomatis.
    _dismissTimer = Timer(const Duration(seconds: 3), () {
      if (!mounted) return;
      Navigator.of(context, rootNavigator: true).pop();
    });
  }

  @override
  void dispose() {
    _dismissTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(24, 40, 24, 40),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(32),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const AnimatedSuccessCheck(
                size: 80,
                color: AppColors.success,
                startDelay: Duration(milliseconds: 200),
                repeat: false,
              ),
              const SizedBox(height: 20),
              const Text(
                'Password Berhasil\nDiperbarui',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 24,
                  height: 1.15,
                  fontWeight: FontWeight.w400,
                  color: Colors.black,
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'Password baru berhasil disimpan',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 15, color: Color(0xFF222222)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PasswordField extends StatelessWidget {
  const _PasswordField({
    required this.label,
    required this.hint,
    required this.controller,
    required this.obscureText,
    required this.onToggleVisibility,
    this.errorText,
    this.onChanged,
  });

  final String label;
  final String hint;
  final TextEditingController controller;
  final bool obscureText;
  final VoidCallback onToggleVisibility;
  final String? errorText;
  final ValueChanged<String>? onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 7),
        TextField(
          controller: controller,
          obscureText: obscureText,
          autocorrect: false,
          enableSuggestions: false,
          onChanged: onChanged,
          style: const TextStyle(fontSize: 12, color: AppColors.textPrimary),
          decoration: InputDecoration(
            hintText: hint,
            errorText: errorText,
            hintStyle: const TextStyle(
              fontSize: 12,
              color: AppColors.textSecondary,
            ),
            filled: true,
            fillColor: AppColors.inputFill,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 13,
            ),
            suffixIcon: IconButton(
              onPressed: onToggleVisibility,
              icon: Icon(
                obscureText
                    ? Icons.visibility_off_outlined
                    : Icons.visibility_outlined,
                size: 19,
                color: AppColors.textSecondary,
              ),
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(50),
              borderSide: BorderSide.none,
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(50),
              borderSide: BorderSide.none,
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(50),
              borderSide: const BorderSide(color: AppColors.primary),
            ),
          ),
        ),
      ],
    );
  }
}

class _PasswordRule extends StatelessWidget {
  const _PasswordRule({required this.text, required this.isMet});

  final String text;
  final bool isMet;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 5),
      child: Row(
        children: [
          Icon(
            isMet ? Icons.check_circle_outline : Icons.circle_outlined,
            size: 14,
            color: isMet ? AppColors.primary : AppColors.textSecondary,
          ),
          const SizedBox(width: 7),
          Text(
            text,
            style: const TextStyle(
              fontSize: 12,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

class _SecurityTipsCard extends StatelessWidget {
  const _SecurityTipsCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: const Color(0xFFE8EFEB)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x12000000),
            blurRadius: 12,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: const BoxDecoration(
                  color: Color(0xFFE4F5EB),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.verified_user_outlined,
                  color: AppColors.primary,
                  size: 21,
                ),
              ),
              const SizedBox(width: 10),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Tips Keamanan',
                      style: TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'Lindungi data keuangan Anda',
                      style: TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          const _SecurityTipItem(
            icon: Icons.check_circle_outline,
            text: 'Hindari memakai tanggal lahir, nama, atau kata yang mudah ditebak.',
          ),
          const SizedBox(height: 12),
          const _SecurityTipItem(
            icon: Icons.check_circle_outline,
            text: 'Gunakan password berbeda dari akun email atau media sosial lainnya.',
          ),
          const SizedBox(height: 12),
          const _SecurityTipItem(
            icon: Icons.devices_outlined,
            text: 'Anda tetap masuk di perangkat ini setelah password berhasil diperbarui.',
          ),
        ],
      ),
    );
  }
}

class _SecurityTipItem extends StatelessWidget {
  const _SecurityTipItem({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 2),
          child: Icon(icon, color: AppColors.primary, size: 18),
        ),
        const SizedBox(width: 9),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 13,
              height: 1.35,
            ),
          ),
        ),
      ],
    );
  }
}