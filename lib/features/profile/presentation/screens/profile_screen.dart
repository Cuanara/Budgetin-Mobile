import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:budgetin_mobile/features/auth/data/datasources/google_auth_service.dart';
import 'package:budgetin_mobile/routes/app_routes.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../core/session/session_password.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/formatter.dart';
import '../../../../shared/widgets/app_bottom_nav.dart';
import '../../../../shared/widgets/brand_logo.dart';
import '../../../../shared/widgets/secondary_button.dart';
import '../../../../shared/widgets/v_gap.dart';
import '../../../dashboard/presentation/widgets/dashboard_card.dart';
import '../../../notification/presentation/widgets/notification_bell.dart';
import '../../domain/entities/user_profile.dart';
import '../controllers/profile_controller.dart';

class ProfileScreen extends GetView<ProfileController> {
  const ProfileScreen({super.key});

  static const double _maxWidth = 480;

  void _showImagePickerOption(BuildContext context, bool canDeletePhoto) {
    if (controller.isUploadingPhoto.value) return;

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppColors.inputBorder,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Pilih Foto Profil',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 16),
                ListTile(
                  leading: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppColors.primarySoft,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.camera_alt_outlined,
                      color: AppColors.primary,
                    ),
                  ),
                  title: const Text(
                    'Ambil dari Kamera',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                  ),
                  onTap: () {
                    Navigator.pop(ctx);
                    controller.pickAndUploadAvatar(ImageSource.camera);
                  },
                ),
                ListTile(
                  leading: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppColors.primarySoft,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.photo_library_outlined,
                      color: AppColors.primary,
                    ),
                  ),
                  title: const Text(
                    'Pilih dari Galeri',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                  ),
                  onTap: () {
                    Navigator.pop(ctx);
                    controller.pickAndUploadAvatar(ImageSource.gallery);
                  },
                ),
                if (canDeletePhoto)
                  ListTile(
                    leading: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: AppColors.expenseSoft,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(
                        Icons.delete_outline,
                        color: AppColors.expense,
                      ),
                    ),
                    title: const Text(
                      'Hapus Foto Profil',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: AppColors.expense,
                      ),
                    ),
                    onTap: () {
                      Navigator.pop(ctx);
                      controller.deleteAvatar();
                    },
                  ),
                const SizedBox(height: 8),
              ],
            ),
          ),
        );
      },
    );
  }

  /// Urutan: nama profil aplikasi, nama akun Google, lalu awalan email.
  String _resolveDisplayName(UserProfile p) {
    final profileName = p.name.trim();
    if (profileName.isNotEmpty && profileName != 'Pengguna') {
      return profileName;
    }

    final googleName = GoogleAuthService.currentProfile?.name?.trim();
    if (googleName != null && googleName.isNotEmpty) {
      return googleName;
    }

    final emailName = p.email.split('@').first.trim();
    if (emailName.isNotEmpty) {
      return emailName;
    }

    return 'Pengguna';
  }

  String? _resolveDisplayPhotoUrl(UserProfile p) {
    final profilePhoto = p.photoUrl?.trim();
    if (profilePhoto != null && profilePhoto.isNotEmpty) {
      return profilePhoto;
    }

    final googlePhoto = GoogleAuthService.currentProfile?.photoUrl?.trim();
    if (googlePhoto != null && googlePhoto.isNotEmpty) {
      return googlePhoto;
    }

    return null;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      bottomNavigationBar: AppBottomNav(
        currentIndex: -1,
        onTap: (index) {
          switch (index) {
            case 0:
              Get.offAllNamed(AppRoutes.dashboard);
              break;
            case 1:
              Get.offAllNamed(AppRoutes.wishlist);
              break;
            case 2:
              Get.offAllNamed(AppRoutes.budget);
              break;
            case 3:
              Get.offAllNamed(AppRoutes.savings);
              break;
            case 4:
              Get.offAllNamed(AppRoutes.history);
              break;
          }
        },
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [AppColors.mint, Colors.white],
            stops: [0, 0.4],
          ),
        ),
        child: SafeArea(
          bottom: false,
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: _maxWidth),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                children: [
                  const _ProfileTopBar(),
                  const VGap(12),
                  Text(
                    Formatter.longDate(DateTime.now()),
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 2),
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
                  Obx(() {
                    final p = controller.profile.value;
                    final isUploading = controller.isUploadingPhoto.value;

                    if (p == null) {
                      if (controller.isLoading.value) {
                        return const Padding(
                          padding: EdgeInsets.symmetric(vertical: 64),
                          child: Center(
                            child: CircularProgressIndicator(
                              color: AppColors.primary,
                            ),
                          ),
                        );
                      }
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 48),
                        child: Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                controller.errorMessage.value ??
                                    'Gagal memuat profil.',
                                style: const TextStyle(
                                  color: AppColors.textSecondary,
                                ),
                              ),
                              TextButton(
                                onPressed: controller.load,
                                style: TextButton.styleFrom(
                                  foregroundColor: AppColors.primary,
                                ),
                                child: const Text('Coba lagi'),
                              ),
                            ],
                          ),
                        ),
                      );
                    }

                    final hasAppPhoto = p.photoUrl?.trim().isNotEmpty == true;
                    final displayName = _resolveDisplayName(p);
                    final displayPhotoUrl = _resolveDisplayPhotoUrl(p);

                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _ProfileCard(
                          profile: p,
                          displayName: displayName,
                          displayPhotoUrl: displayPhotoUrl,
                          isUploadingPhoto: isUploading,
                          onTapEditPhoto: isUploading
                              ? null
                              : () => _showImagePickerOption(
                                  context,
                                  hasAppPhoto,
                                ),
                          onSaveName: (name) {
                            controller.updateName(name);
                          },
                        ),
                        const VGap(12),
                        _AccountCard(
                          profile: p,
                          onChangePassword: () {
                            Get.toNamed(
                              AppRoutes.changePassword,
                              arguments: {'email': p.email},
                            );
                          },
                        ),
                        const VGap(12),
                        _NotificationSettingsCard(
                          profile: p,
                          onChanged: controller.togglePreference,
                        ),
                      ],
                    );
                  }),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ProfileTopBar extends StatelessWidget {
  const _ProfileTopBar();

  @override
  Widget build(BuildContext context) {
    return const Row(
      children: [BrandLogo(), Spacer(), NotificationBell(size: 40)],
    );
  }
}

class _ProfileCard extends StatefulWidget {
  const _ProfileCard({
    required this.profile,
    required this.displayName,
    required this.displayPhotoUrl,
    required this.isUploadingPhoto,
    required this.onTapEditPhoto,
    required this.onSaveName,
  });

  final UserProfile profile;
  final String displayName;
  final String? displayPhotoUrl;
  final bool isUploadingPhoto;
  final VoidCallback? onTapEditPhoto;
  final ValueChanged<String> onSaveName;

  @override
  State<_ProfileCard> createState() => _ProfileCardState();
}

class _ProfileCardState extends State<_ProfileCard> {
  final _nameFormKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  bool _isEditingName = false;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.displayName);
  }

  @override
  void didUpdateWidget(covariant _ProfileCard oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (!_isEditingName && oldWidget.displayName != widget.displayName) {
      _nameController.text = widget.displayName;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  void _startEditingName() {
    if (widget.isUploadingPhoto) return;
    _nameController.text = widget.displayName;
    setState(() => _isEditingName = true);
  }

  void _cancelEditingName() {
    FocusScope.of(context).unfocus();
    _nameController.text = widget.displayName;
    setState(() => _isEditingName = false);
  }

  void _saveName() {
    if (!(_nameFormKey.currentState?.validate() ?? false)) return;

    final name = _nameController.text.trim();
    FocusScope.of(context).unfocus();
    setState(() => _isEditingName = false);
    widget.onSaveName(name);
  }

  Widget _buildAvatarImage(String imageUrl) {
    if (imageUrl.startsWith('http://') || imageUrl.startsWith('https://')) {
      return Image.network(
        imageUrl,
        width: 96,
        height: 96,
        fit: BoxFit.cover,
        // Foto lama tetap tampil selagi foto baru dimuat.
        gaplessPlayback: true,
        // Melewati halaman peringatan ngrok versi gratis.
        headers: const {'ngrok-skip-browser-warning': 'true'},
        frameBuilder: (_, child, frame, wasSync) =>
            wasSync || frame != null ? child : _buildFallbackInitial(),
        errorBuilder: (_, error, __) {
          debugPrint('[avatar] gagal memuat $imageUrl : $error');
          return _buildGoogleOrInitial(imageUrl);
        },
      );
    }

    final filePath = imageUrl.startsWith('file://')
        ? Uri.parse(imageUrl).toFilePath()
        : imageUrl;
    final file = File(filePath);

    if (!file.existsSync()) {
      debugPrint('[avatar] file tidak ditemukan: $imageUrl');
      return _buildGoogleOrInitial(imageUrl);
    }

    return Image.file(
      file,
      width: 96,
      height: 96,
      fit: BoxFit.cover,
      gaplessPlayback: true,
      errorBuilder: (_, error, __) {
        debugPrint('[avatar] gagal membaca $imageUrl : $error');
        return _buildGoogleOrInitial(imageUrl);
      },
    );
  }

  /// Cadangan jika foto aplikasi gagal: foto Google, lalu huruf nama.
  Widget _buildGoogleOrInitial(String failedUrl) {
    final googlePhoto = GoogleAuthService.currentProfile?.photoUrl?.trim();

    if (googlePhoto == null ||
        googlePhoto.isEmpty ||
        googlePhoto == failedUrl) {
      return _buildFallbackInitial();
    }

    return Image.network(
      googlePhoto,
      width: 96,
      height: 96,
      fit: BoxFit.cover,
      errorBuilder: (_, __, ___) => _buildFallbackInitial(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final imageUrl = widget.displayPhotoUrl?.trim();
    final hasPhoto = imageUrl != null && imageUrl.isNotEmpty;

    return DashboardCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Stack(
              alignment: Alignment.center,
              children: [
                Container(
                  width: 96,
                  height: 96,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppColors.primary,
                    border: Border.all(color: Colors.white, width: 3),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x15000000),
                        blurRadius: 8,
                        offset: Offset(0, 3),
                      ),
                    ],
                  ),
                  child: ClipOval(
                    child: hasPhoto
                        ? _buildAvatarImage(imageUrl)
                        : _buildFallbackInitial(),
                  ),
                ),
                if (widget.isUploadingPhoto)
                  Container(
                    width: 96,
                    height: 96,
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      color: Color(0x88000000),
                    ),
                    child: const Center(
                      child: SizedBox(
                        width: 24,
                        height: 24,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.5,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const VGap(12),

          if (_isEditingName) _buildNameEditor() else _buildNameDisplay(),

          if (!_isEditingName) ...[
            if (widget.profile.joinedAt != null) ...[
              const SizedBox(height: 8),
              Text(
                'Bergabung ${Formatter.shortDate(widget.profile.joinedAt!)}',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 11,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
            const VGap(14),
            SecondaryButton(
              label: widget.isUploadingPhoto
                  ? 'Memproses Foto...'
                  : (hasPhoto ? 'Ubah Foto Profil' : 'Tambah Foto Profil'),
              onPressed: widget.onTapEditPhoto,
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildNameDisplay() {
    return Center(
      child: InkWell(
        onTap: _startEditingName,
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(
                child: Text(
                  widget.displayName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              const Icon(
                Icons.edit_outlined,
                size: 16,
                color: AppColors.textSecondary,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNameEditor() {
    return Form(
      key: _nameFormKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Nama',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 6),
          TextFormField(
            controller: _nameController,
            autofocus: true,
            maxLength: 30,
            textCapitalization: TextCapitalization.words,
            textInputAction: TextInputAction.done,
            style: const TextStyle(fontSize: 16, color: AppColors.textPrimary),
            decoration: InputDecoration(
              hintText: 'Masukkan nama kamu',
              filled: true,
              fillColor: Colors.white,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 18,
                vertical: 13,
              ),
              counterStyle: const TextStyle(
                fontSize: 12,
                color: AppColors.textSecondary,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(18),
                borderSide: const BorderSide(
                  color: AppColors.primary,
                  width: 1.5,
                ),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(18),
                borderSide: const BorderSide(
                  color: AppColors.primary,
                  width: 1.5,
                ),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(18),
                borderSide: const BorderSide(
                  color: AppColors.primary,
                  width: 1.8,
                ),
              ),
            ),
            validator: (value) {
              if (value == null || value.trim().isEmpty) {
                return 'Nama tidak boleh kosong';
              }
              return null;
            },
            onFieldSubmitted: (_) => _saveName(),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 48,
                  child: OutlinedButton(
                    onPressed: _cancelEditingName,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.textPrimary,
                      backgroundColor: Colors.white,
                      side: const BorderSide(color: AppColors.inputBorder),
                      shape: const StadiumBorder(),
                    ),
                    child: const Text(
                      'Batal',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: SizedBox(
                  height: 48,
                  child: ElevatedButton(
                    onPressed: _saveName,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: const StadiumBorder(),
                    ),
                    child: const Text(
                      'Simpan',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildFallbackInitial() {
    final name = widget.displayName.trim();
    final initial = name.isEmpty
        ? widget.profile.initial
        : name[0].toUpperCase();

    return Center(
      child: Text(
        initial,
        style: const TextStyle(
          fontSize: 38,
          fontWeight: FontWeight.w800,
          color: Colors.white,
        ),
      ),
    );
  }
}

class _AccountCard extends StatelessWidget {
  const _AccountCard({required this.profile, required this.onChangePassword});

  final UserProfile profile;
  final VoidCallback onChangePassword;

  @override
  Widget build(BuildContext context) {
    return DashboardCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Akun',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
          ),
          const VGap(12),
          _ReadOnlyField(label: 'Email', value: profile.email),
          const VGap(12),
          const _PasswordField(),
          const VGap(12),
          Align(
            alignment: Alignment.centerRight,
            child: OutlinedButton(
              onPressed: onChangePassword,
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.textPrimary,
                backgroundColor: Colors.white,
                side: const BorderSide(color: AppColors.inputBorder),
                shape: const StadiumBorder(),
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 10,
                ),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: const Text(
                'Ubah Password',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PasswordField extends StatefulWidget {
  const _PasswordField();

  @override
  State<_PasswordField> createState() => _PasswordFieldState();
}

class _PasswordFieldState extends State<_PasswordField> {
  static const _autoHide = Duration(seconds: 8);

  bool _visible = false;
  Timer? _timer;

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _toggle() {
    _timer?.cancel();
    setState(() => _visible = !_visible);

    if (_visible) {
      _timer = Timer(_autoHide, () {
        if (mounted) setState(() => _visible = false);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final pw = SessionPassword.value ?? '';
    final available = pw.isNotEmpty;

    final String text;
    var muted = false;

    if (!_visible) {
      final dots = available ? math.min(16, math.max(6, pw.length)) : 10;
      text = '•' * dots;
    } else if (available) {
      text = pw;
    } else {
      text = 'Tidak tersedia di sesi ini';
      muted = true;
    }

    return _ReadOnlyField(
      label: 'Password',
      value: text,
      muted: muted,
      trailing: InkWell(
        onTap: _toggle,
        customBorder: const CircleBorder(),
        child: Padding(
          padding: const EdgeInsets.all(4),
          child: Icon(
            _visible
                ? Icons.visibility_outlined
                : Icons.visibility_off_outlined,
            size: 18,
            color: AppColors.textSecondary,
          ),
        ),
      ),
    );
  }
}

class _ReadOnlyField extends StatelessWidget {
  const _ReadOnlyField({
    required this.label,
    required this.value,
    this.trailing,
    this.muted = false,
  });

  final String label;
  final String value;
  final Widget? trailing;
  final bool muted;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 6),
        Container(
          width: double.infinity,
          height: 42,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            color: AppColors.inputFill,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13,
                    color: muted
                        ? AppColors.textSecondary
                        : AppColors.textPrimary,
                  ),
                ),
              ),
              if (trailing != null) trailing!,
            ],
          ),
        ),
      ],
    );
  }
}

class _NotificationSettingsCard extends StatelessWidget {
  const _NotificationSettingsCard({
    required this.profile,
    required this.onChanged,
  });

  final UserProfile profile;
  final void Function(NotificationPreference preference, bool value) onChanged;

  static const _items = <(NotificationPreference, String, String)>[
    (
      NotificationPreference.delayEnded,
      'Masa tunda berakhir',
      'Tanya jadi dibeli atau tidak',
    ),
    (
      NotificationPreference.dayBefore,
      'Pengingat sehari sebelumnya',
      'Satu pengingat sebelum masa tunda habis',
    ),
    (
      NotificationPreference.balanceEnough,
      'Saldo sudah cukup',
      'Kabari saat saldo mencukupi',
    ),
    (
      NotificationPreference.transactionSuccess,
      'Transaksi berhasil',
      'Notifikasi setelah menyimpan transaksi',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return DashboardCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Notifikasi',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 4),
          for (var i = 0; i < _items.length; i++) ...[
            if (i > 0) const Divider(height: 1, color: AppColors.inputBorder),
            _PreferenceTile(
              title: _items[i].$2,
              subtitle: _items[i].$3,
              value: profile.isEnabled(_items[i].$1),
              onChanged: (v) => onChanged(_items[i].$1, v),
            ),
          ],
        ],
      ),
    );
  }
}

class _PreferenceTile extends StatelessWidget {
  const _PreferenceTile({
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Switch(
            value: value,
            onChanged: onChanged,
            materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
            thumbColor: const WidgetStatePropertyAll(Colors.white),
            trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
            trackColor: WidgetStateProperty.resolveWith(
              (states) => states.contains(WidgetState.selected)
                  ? AppColors.success
                  : AppColors.inputBorder,
            ),
          ),
        ],
      ),
    );
  }
}