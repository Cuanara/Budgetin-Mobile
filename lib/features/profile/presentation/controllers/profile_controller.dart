import 'package:budgetin_mobile/core/theme/app_colors.dart';
import 'package:budgetin_mobile/features/profile/domain/usecases/change_password_usecase.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_cropper/image_cropper.dart';

import 'dart:io';

import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../shared/widgets/app_toast.dart';

import '../../../../core/usecase/usecase.dart';
import '../../domain/entities/user_profile.dart';
import '../../domain/usecases/get_profile_usecase.dart';
import '../../domain/usecases/update_notification_preference_usecase.dart';

class ProfileController extends GetxController {
  ProfileController(
    this._getProfile,
    this._updatePreference,
    this._changePassword,
  );

  final GetProfileUseCase _getProfile;
  final UpdateNotificationPreferenceUseCase _updatePreference;
  final ChangePasswordUseCase _changePassword;

  final isChangingPassword = false.obs;

  final profile = Rxn<UserProfile>();
  final isLoading = true.obs;
  final errorMessage = RxnString();

  final ImagePicker _picker = ImagePicker();
  final isUploadingPhoto = false.obs;

  String _displayNameKey(UserProfile user) {
    final email = user.email.trim().toLowerCase();
    final identity = email.isNotEmpty ? email : user.id;
    return 'budgetin.display_name.$identity';
  }

  @override
  void onInit() {
    super.onInit();
    load();
  }

  Future<void> load() async {
    isLoading.value = true;
    errorMessage.value = null;

    try {
      final result = await _getProfile(const NoParams());
      UserProfile? loadedProfile;

      result.fold(
        (failure) {
          errorMessage.value = failure.message;
        },
        (data) {
          loadedProfile = data;
        },
      );

      if (loadedProfile != null) {
        // Tampilkan data backend dulu.
        profile.value = loadedProfile;

        // Jika ada nama pilihan yang tersimpan di perangkat, gunakan itu.
        final preferences = await SharedPreferences.getInstance();
        final savedName = preferences
            .getString(_displayNameKey(loadedProfile!))
            ?.trim();

        if (savedName != null && savedName.isNotEmpty) {
          profile.value = loadedProfile!.copyWith(name: savedName);
        }
      }
    } catch (e) {
      errorMessage.value = 'Gagal memuat profil.';
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> togglePreference(NotificationPreference p, bool value) async {
    final current = profile.value;
    if (current == null) return;

    profile.value = current.copyWithPreference(
      p,
      value,
    ); // langsung berubah di layar

    final result = await _updatePreference(PreferenceChange(p, value));
    result.fold((failure) {
      // gagal: kembalikan toggle ke nilai semula
      profile.value = profile.value?.copyWithPreference(p, !value);
      Get.snackbar(
        'Gagal menyimpan',
        failure.message,
        snackPosition: SnackPosition.BOTTOM,
        margin: const EdgeInsets.all(16),
      );
    }, (_) {});
  }

  Future<void> pickAndUploadAvatar(ImageSource source) async {
    try {
      // 1. Ambil foto dari kamera/galeri
      final XFile? pickedFile = await _picker.pickImage(
        source: source,
        maxWidth: 1024,
        maxHeight: 1024,
        imageQuality: 85,
      );

      if (pickedFile == null) return;

      // 2. Buka layar Crop Foto (Khusus Android)
      final CroppedFile? croppedFile = await ImageCropper().cropImage(
        sourcePath: pickedFile.path,
        aspectRatio: const CropAspectRatio(ratioX: 1, ratioY: 1),
        uiSettings: [
          AndroidUiSettings(
            toolbarTitle: 'Sesuaikan Foto',
            toolbarColor: AppColors.primary,
            toolbarWidgetColor: Colors.white,
            activeControlsWidgetColor: AppColors.primary,
            initAspectRatio: CropAspectRatioPreset.square,
            cropStyle: CropStyle.circle, // Crop bentuk bulat
            lockAspectRatio: true,
            hideBottomControls: false,
          ),
        ],
      );

      // Jika user membatalkan crop
      if (croppedFile == null) return;

      isUploadingPhoto.value = true;
      final file = File(croppedFile.path);

      // 3. Simpan path hasil crop ke model profil
      if (profile.value != null) {
        profile.value = profile.value!.copyWith(photoUrl: file.path);
      }

      AppToast.success('Foto profil berhasil diperbarui');
    } catch (e) {
      AppToast.error('Gagal memproses foto: $e');
    } finally {
      isUploadingPhoto.value = false;
    }
  }

  Future<void> deleteAvatar() async {
    try {
      isUploadingPhoto.value = true;

      // HAPUS FOTO PROFILE
      final current = profile.value;
      if (current != null) {
        profile.value = UserProfile(
          id: current.id,
          name: current.name,
          email: current.email,
          occupation: current.occupation,
          joinedAt: current.joinedAt,
          preferences: current.preferences,
          photoUrl: null, // Set ke null
        );
      }

      AppToast.success('Foto profil berhasil dihapus');
    } catch (e) {
      AppToast.error('Gagal menghapus foto profil');
    } finally {
      isUploadingPhoto.value = false;
    }
  }

  Future<void> updateName(String newName) async {
    final trimmed = newName.trim();
    if (trimmed.isEmpty) return;

    final current = profile.value;
    if (current == null) {
      AppToast.error('Profil belum dimuat.');
      return;
    }

    try {
      final preferences = await SharedPreferences.getInstance();
      await preferences.setString(_displayNameKey(current), trimmed);

      profile.value = current.copyWith(name: trimmed);
      AppToast.success('Nama disimpan di perangkat ini');
    } catch (e) {
      AppToast.error('Gagal menyimpan nama: $e');
    }
  }

  Future<String?> changePassword({
    required String currentPassword,
    required String newPassword,
    required String passwordConfirmation,
  }) async {
    if (isChangingPassword.value) {
      return 'Sedang memperbarui password.';
    }

    isChangingPassword.value = true;

    try {
      final result = await _changePassword(
        ChangePasswordParams(
          currentPassword: currentPassword,
          newPassword: newPassword,
          passwordConfirmation: passwordConfirmation,
        ),
      );

      String? error;

      result.fold(
        (failure) {
          error = failure.message;
          debugPrint(
            '❌ [Profile] gagal memperbarui password: ${failure.message}',
          );
        },
        (_) {
          debugPrint('✅ [Profile] password berhasil diperbarui');
        },
      );

      return error;
    } finally {
      isChangingPassword.value = false;
    }
  }
}
