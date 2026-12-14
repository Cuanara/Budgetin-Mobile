import 'dart:io';

import 'package:budgetin_mobile/core/theme/app_colors.dart';
import 'package:budgetin_mobile/features/profile/domain/usecases/change_password_usecase.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_cropper/image_cropper.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/usecase/usecase.dart';
import '../../../../shared/widgets/app_toast.dart';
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

  /// Foto dari API. Foto pilihan pengguna yang tersimpan di perangkat
  /// akan dipakai sebagai foto utama di atas foto ini.
  String? _remotePhotoUrl;

  String _userIdentity(UserProfile user) {
    final id = user.id.trim();
    if (id.isNotEmpty) return id;

    return user.email.trim().toLowerCase();
  }

  String _displayNameKey(UserProfile user) {
    final email = user.email.trim().toLowerCase();
    final identity = email.isNotEmpty ? email : user.id;
    return 'budgetin.display_name.$identity';
  }

  String _avatarPathKey(UserProfile user) {
    return 'budgetin.avatar_path.${_userIdentity(user)}';
  }

  Future<String?> _readSavedAvatarPath(
    UserProfile user,
    SharedPreferences preferences,
  ) async {
    final key = _avatarPathKey(user);
    final path = preferences.getString(key)?.trim();

    if (path == null || path.isEmpty) return null;

    if (await File(path).exists()) return path;

    // File sudah tidak tersedia, jadi hapus path yang sudah tidak valid.
    await preferences.remove(key);
    return null;
  }

  String _safeFileIdentity(UserProfile user) {
    final identity = _userIdentity(user)
        .replaceAll(RegExp(r'[^A-Za-z0-9_-]'), '_');

    return identity.isEmpty ? 'user' : identity;
  }

  String _fileExtension(String path) {
    final fileName = path.split(Platform.pathSeparator).last;
    final dotIndex = fileName.lastIndexOf('.');

    if (dotIndex < 0) return '.jpg';

    final extension = fileName.substring(dotIndex).toLowerCase();
    const allowedExtensions = {'.jpg', '.jpeg', '.png', '.webp'};

    return allowedExtensions.contains(extension) ? extension : '.jpg';
  }

  Future<void> _deleteLocalAvatarFile(String? path) async {
    final normalizedPath = path?.trim();
    if (normalizedPath == null || normalizedPath.isEmpty) return;

    try {
      final file = File(normalizedPath);
      if (await file.exists()) {
        await file.delete();
      }
    } catch (_) {
      // Gagal menghapus file lama tidak menghalangi perubahan profil.
    }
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

      if (loadedProfile == null) return;

      _remotePhotoUrl = loadedProfile!.photoUrl;

      final preferences = await SharedPreferences.getInstance();
      final savedName = preferences
          .getString(_displayNameKey(loadedProfile!))
          ?.trim();

      final savedAvatarPath = await _readSavedAvatarPath(
        loadedProfile!,
        preferences,
      );

      profile.value = loadedProfile!.copyWith(
        name: savedName != null && savedName.isNotEmpty
            ? savedName
            : loadedProfile!.name,
        photoUrl: savedAvatarPath ?? loadedProfile!.photoUrl,
      );
    } catch (e) {
      errorMessage.value = 'Gagal memuat profil.';
      debugPrint('❌ [Profile] gagal memuat profil: $e');
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> togglePreference(
    NotificationPreference preference,
    bool value,
  ) async {
    final current = profile.value;
    if (current == null) return;

    profile.value = current.copyWithPreference(preference, value);

    final result = await _updatePreference(
      PreferenceChange(preference, value),
    );

    result.fold(
      (failure) {
        profile.value = profile.value?.copyWithPreference(
          preference,
          !value,
        );

        Get.snackbar(
          'Gagal menyimpan',
          failure.message,
          snackPosition: SnackPosition.BOTTOM,
          margin: const EdgeInsets.all(16),
        );
      },
      (_) {},
    );
  }

  Future<void> pickAndUploadAvatar(ImageSource source) async {
    try {
      final pickedFile = await _picker.pickImage(
        source: source,
        maxWidth: 1024,
        maxHeight: 1024,
        imageQuality: 85,
      );

      if (pickedFile == null) return;

      final croppedFile = await ImageCropper().cropImage(
        sourcePath: pickedFile.path,
        aspectRatio: const CropAspectRatio(ratioX: 1, ratioY: 1),
        uiSettings: [
          AndroidUiSettings(
            toolbarTitle: 'Sesuaikan Foto',
            toolbarColor: AppColors.primary,
            toolbarWidgetColor: Colors.white,
            activeControlsWidgetColor: AppColors.primary,
            initAspectRatio: CropAspectRatioPreset.square,
            cropStyle: CropStyle.circle,
            lockAspectRatio: true,
            hideBottomControls: false,
          ),
        ],
      );

      if (croppedFile == null) return;

      final current = profile.value;
      if (current == null) {
        AppToast.error('Profil belum dimuat.');
        return;
      }

      isUploadingPhoto.value = true;

      final appDirectory = await getApplicationSupportDirectory();
      final avatarDirectory = Directory(
        '${appDirectory.path}'
        '${Platform.pathSeparator}'
        'profile_avatars',
      );

      await avatarDirectory.create(recursive: true);

      final extension = _fileExtension(croppedFile.path);
      final fileName =
          'avatar_${_safeFileIdentity(current)}_'
          '${DateTime.now().millisecondsSinceEpoch}$extension';

      final savedFile = await File(croppedFile.path).copy(
        '${avatarDirectory.path}${Platform.pathSeparator}$fileName',
      );

      final preferences = await SharedPreferences.getInstance();
      final key = _avatarPathKey(current);
      final oldPath = preferences.getString(key);

      final isSaved = await preferences.setString(key, savedFile.path);
      if (!isSaved) {
        await _deleteLocalAvatarFile(savedFile.path);
        throw StateError('Path foto gagal disimpan.');
      }

      // ProfileScreen dan menu akun langsung memakai foto yang baru dipilih.
      profile.value = current.copyWith(photoUrl: savedFile.path);

      if (oldPath != savedFile.path) {
        await _deleteLocalAvatarFile(oldPath);
      }

      AppToast.success('Foto profil berhasil diperbarui');
    } catch (e) {
      AppToast.error('Gagal memproses foto: $e');
    } finally {
      isUploadingPhoto.value = false;
    }
  }

  Future<void> deleteAvatar() async {
    final current = profile.value;
    if (current == null) return;

    try {
      isUploadingPhoto.value = true;

      final preferences = await SharedPreferences.getInstance();
      final key = _avatarPathKey(current);
      final savedPath = preferences.getString(key);

      await preferences.remove(key);

      // Kembali ke foto dari API jika tersedia.
      profile.value = UserProfile(
        id: current.id,
        name: current.name,
        email: current.email,
        occupation: current.occupation,
        photoUrl: _remotePhotoUrl,
        joinedAt: current.joinedAt,
        preferences: current.preferences,
      );

      await _deleteLocalAvatarFile(savedPath);

      AppToast.success('Foto profil berhasil dihapus');
    } catch (e) {
      AppToast.error('Gagal menghapus foto profil: $e');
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