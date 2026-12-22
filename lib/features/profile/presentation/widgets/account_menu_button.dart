import 'dart:io';

import 'package:budgetin_mobile/features/auth/data/datasources/google_auth_service.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../routes/app_routes.dart';
import '../../../../shared/widgets/logout_confirm_dialog.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../../notification/presentation/controllers/notification_controller.dart';
import '../controllers/profile_controller.dart';

enum _AccountAction { settings, logout }

class AccountMenuButton extends StatelessWidget {
  const AccountMenuButton({super.key, this.size = 36});

  final double size;

  Future<void> _logout() async {
    await Get.find<AuthController>().logout();

    // Bersihkan state akun lama supaya tidak terbawa ke akun berikutnya.
    Get.delete<NotificationController>(force: true);
    Get.delete<ProfileController>(force: true);
  }

  Future<void> _confirmLogout(BuildContext context) async {
    final confirmed = await showLogoutConfirmDialog(context);

    if (confirmed != true) return;

    await _logout();
  }

  /// Urutan: nama profil aplikasi, nama akun Google, lalu awalan email.
  String _displayName(String? name, String? email) {
    final profileName = name?.trim() ?? '';
    if (profileName.isNotEmpty && profileName != 'Pengguna') {
      return profileName;
    }

    final googleName = GoogleAuthService.currentProfile?.name?.trim();
    if (googleName != null && googleName.isNotEmpty) {
      return googleName;
    }

    final emailName = (email ?? '').split('@').first.trim();
    if (emailName.isNotEmpty) {
      return emailName;
    }

    return 'Pengguna';
  }

  String? _displayPhoto(String? profilePhoto) {
    final appPhoto = profilePhoto?.trim();

    if (appPhoto != null && appPhoto.isNotEmpty) {
      return appPhoto;
    }

    final googlePhoto = GoogleAuthService.currentProfile?.photoUrl?.trim();

    if (googlePhoto != null && googlePhoto.isNotEmpty) {
      return googlePhoto;
    }

    return null;
  }

  String _displayInitial(String name, String? fallback) {
    final trimmedName = name.trim();

    if (trimmedName.isNotEmpty) {
      return trimmedName[0].toUpperCase();
    }

    final trimmedFallback = fallback?.trim();

    if (trimmedFallback != null && trimmedFallback.isNotEmpty) {
      return trimmedFallback;
    }

    return '?';
  }

  @override
  Widget build(BuildContext context) {
    final profileController = Get.find<ProfileController>();

    return PopupMenuButton<_AccountAction>(
      tooltip: 'Akun',
      position: PopupMenuPosition.under,
      offset: const Offset(0, 8),
      color: Colors.white,
      surfaceTintColor: Colors.transparent,
      shadowColor: Colors.black26,
      elevation: 8,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      constraints: const BoxConstraints(
        minWidth: 240,
        maxWidth: 240,
      ),
      onSelected: (action) async {
        switch (action) {
          case _AccountAction.settings:
            Get.toNamed(AppRoutes.profile);
            break;

          case _AccountAction.logout:
            await _confirmLogout(context);
            break;
        }
      },
      itemBuilder: (_) {
        final profile = profileController.profile.value;
        final displayName = _displayName(profile?.name, profile?.email);
        final displayPhoto = _displayPhoto(profile?.photoUrl);
        final displayInitial = _displayInitial(
          displayName,
          profile?.initial,
        );

        final googleEmail =
            GoogleAuthService.currentProfile?.email?.trim();

        final displayEmail =
            googleEmail != null && googleEmail.isNotEmpty
                ? googleEmail
                : (profile?.email ?? '').trim();

        return [
          PopupMenuItem<_AccountAction>(
            enabled: false,
            height: 64,
            child: Row(
              children: [
                _Avatar(
                  initial: displayInitial,
                  photoUrl: displayPhoto,
                  size: 36,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        displayName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      if (displayEmail.isNotEmpty)
                        Text(
                          displayEmail,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.textSecondary,
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const PopupMenuDivider(height: 1),
          const PopupMenuItem<_AccountAction>(
            value: _AccountAction.settings,
            child: Row(
              children: [
                Icon(
                  Icons.person_outline,
                  size: 18,
                  color: AppColors.textPrimary,
                ),
                SizedBox(width: 12),
                Text(
                  'Pengaturan Akun',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
              ],
            ),
          ),
          PopupMenuItem<_AccountAction>(
            value: _AccountAction.logout,
            padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 12,
              ),
              decoration: BoxDecoration(
                color: AppColors.errorBg,
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Row(
                children: [
                  Icon(
                    Icons.logout,
                    size: 18,
                    color: AppColors.error,
                  ),
                  SizedBox(width: 12),
                  Text(
                    'Keluar',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: AppColors.error,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ];
      },
      child: Obx(() {
        final profile = Get.find<ProfileController>().profile.value;
        final displayName = _displayName(profile?.name, profile?.email);

        return _Avatar(
          initial: _displayInitial(displayName, profile?.initial),
          photoUrl: _displayPhoto(profile?.photoUrl),
          size: size,
        );
      }),
    );
  }
}

class _Avatar extends StatelessWidget {
  const _Avatar({
    required this.initial,
    required this.size,
    this.photoUrl,
  });

  final String initial;
  final double size;
  final String? photoUrl;

  @override
  Widget build(BuildContext context) {
    final normalizedPhotoUrl = photoUrl?.trim();
    final hasPhoto =
        normalizedPhotoUrl != null && normalizedPhotoUrl.isNotEmpty;

    return Container(
      width: size,
      height: size,
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        color: AppColors.primary,
      ),
      child: ClipOval(
        child: !hasPhoto
            ? _buildInitial()
            : _buildPhoto(normalizedPhotoUrl!),
      ),
    );
  }

  Widget _buildPhoto(String url) {
    if (url.startsWith('http://') || url.startsWith('https://')) {
      return Image.network(
        url,
        width: size,
        height: size,
        fit: BoxFit.cover,
        // Foto lama tetap tampil selagi foto baru dimuat.
        gaplessPlayback: true,
        // Melewati halaman peringatan ngrok versi gratis.
        headers: const {'ngrok-skip-browser-warning': 'true'},
        frameBuilder: (_, child, frame, wasSync) =>
            wasSync || frame != null ? child : _buildInitial(),
        errorBuilder: (_, error, __) {
          debugPrint('[avatar] gagal memuat $url : $error');
          return _buildGoogleOrInitial(url);
        },
      );
    }

    final filePath =
        url.startsWith('file://') ? Uri.parse(url).toFilePath() : url;

    return Image.file(
      File(filePath),
      width: size,
      height: size,
      fit: BoxFit.cover,
      gaplessPlayback: true,
      errorBuilder: (_, error, __) {
        debugPrint('[avatar] gagal membaca $url : $error');
        return _buildGoogleOrInitial(url);
      },
    );
  }

  /// Cadangan jika foto aplikasi gagal: foto Google, lalu huruf nama.
  Widget _buildGoogleOrInitial(String failedUrl) {
    final googlePhoto = GoogleAuthService.currentProfile?.photoUrl?.trim();

    if (googlePhoto == null ||
        googlePhoto.isEmpty ||
        googlePhoto == failedUrl) {
      return _buildInitial();
    }

    return Image.network(
      googlePhoto,
      width: size,
      height: size,
      fit: BoxFit.cover,
      errorBuilder: (_, __, ___) => _buildInitial(),
    );
  }

  Widget _buildInitial() {
    final value = initial.trim();
    final displayedInitial = value.isEmpty ? '?' : value;

    return Center(
      child: Text(
        displayedInitial,
        style: TextStyle(
          fontSize: size * 0.4,
          fontWeight: FontWeight.w800,
          color: Colors.white,
        ),
      ),
    );
  }
}