import 'dart:io';

import 'package:budgetin_mobile/core/theme/app_colors.dart';
import 'package:budgetin_mobile/features/profile/domain/repositories/profile_repository.dart';
import 'package:budgetin_mobile/features/profile/domain/usecases/change_password_usecase.dart';
import 'package:dartz/dartz.dart' show Either;
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_cropper/image_cropper.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/errors/failure.dart';
import '../../../../core/usecase/usecase.dart';
import '../../../../shared/widgets/app_toast.dart';
import '../../domain/entities/user_profile.dart';
import '../../domain/usecases/get_profile_usecase.dart';
import '../../domain/usecases/update_notification_preference_usecase.dart';

class UpdateUserProfileParams {
  const UpdateUserProfileParams({
    required this.userId,
    required this.name,
    this.occupation,
    this.phoneNumber,
  });

  final String userId;
  final String name;
  final String? occupation;
  final String? phoneNumber;
}

class PatchUserProfileParams {
  const PatchUserProfileParams({
    required this.userId,
    this.name,
    this.occupation,
    this.phoneNumber,
    this.avatarFilePath,
  });

  final String userId;
  final String? name;
  final String? occupation;
  final String? phoneNumber;
  final String? avatarFilePath;
}

class NotificationSettingsPayload {
  const NotificationSettingsPayload({
    this.id,
    required this.delayEnded,
    required this.dayBefore,
    required this.balanceEnough,
    required this.transactionSuccess,
  });

  final String? id;
  final bool delayEnded;
  final bool dayBefore;
  final bool balanceEnough;
  final bool transactionSuccess;

  factory NotificationSettingsPayload.fromUserProfile(
    UserProfile profile, {
    String? id,
  }) {
    return NotificationSettingsPayload(
      id: id,
      delayEnded: profile.isEnabled(NotificationPreference.delayEnded),
      dayBefore: profile.isEnabled(NotificationPreference.dayBefore),
      balanceEnough: profile.isEnabled(NotificationPreference.balanceEnough),
      transactionSuccess: profile.isEnabled(
        NotificationPreference.transactionSuccess,
      ),
    );
  }

  NotificationSettingsPayload copyWith({
    String? id,
    bool? delayEnded,
    bool? dayBefore,
    bool? balanceEnough,
    bool? transactionSuccess,
  }) {
    return NotificationSettingsPayload(
      id: id ?? this.id,
      delayEnded: delayEnded ?? this.delayEnded,
      dayBefore: dayBefore ?? this.dayBefore,
      balanceEnough: balanceEnough ?? this.balanceEnough,
      transactionSuccess: transactionSuccess ?? this.transactionSuccess,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'settings': {
        'notifications': {'wishlist_delay_ended': delayEnded},
      },
    };
  }
}

class ProfileController extends GetxController {
  ProfileController(
    this._getProfile,
    this._updatePreference,
    this._changePassword, {
    this._repository,
    this.onPutProfile,
    this.onPatchProfile,
    this.onDeleteAvatar,
  });

  final GetProfileUseCase _getProfile;
  final UpdateNotificationPreferenceUseCase _updatePreference;
  final ChangePasswordUseCase _changePassword;
  final ProfileRepository? _repository;

  final Future<Either<Failure, UserProfile>> Function(UpdateUserProfileParams)?
  onPutProfile;

  final Future<Either<Failure, UserProfile>> Function(PatchUserProfileParams)?
  onPatchProfile;

  final Future<Either<Failure, UserProfile>> Function()? onDeleteAvatar;

  final isChangingPassword = false.obs;
  final isSavingProfile = false.obs;
  final isSyncingSettings = false.obs;
  final profile = Rxn<UserProfile>();
  final isLoading = true.obs;
  final errorMessage = RxnString();

  final ImagePicker _picker = ImagePicker();
  final isUploadingPhoto = false.obs;

  String? _remotePhotoUrl;
  String? _settingsId;

  ProfileRepository get _settingsRepo =>
      _repository ?? _updatePreference.repository;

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
    } catch (_) {}
  }

  UserProfile _applySettingsToProfile(
    UserProfile baseProfile,
    NotificationSettingsPayload settings,
  ) {
    return baseProfile
        .copyWithPreference(
          NotificationPreference.delayEnded,
          settings.delayEnded,
        )
        .copyWithPreference(
          NotificationPreference.dayBefore,
          settings.dayBefore,
        )
        .copyWithPreference(
          NotificationPreference.balanceEnough,
          settings.balanceEnough,
        )
        .copyWithPreference(
          NotificationPreference.transactionSuccess,
          settings.transactionSuccess,
        );
  }

  String _toggleKey(UserProfile user, NotificationPreference preference) =>
      'budgetin.toggle.${_userIdentity(user)}.${preference.name}';

  Future<void> _saveToggle(
    UserProfile user,
    NotificationPreference preference,
    bool value,
  ) async {
    final storage = await SharedPreferences.getInstance();
    await storage.setBool(_toggleKey(user, preference), value);
  }

  /// Pilihan yang disimpan di HP menang atas data server.
  Future<void> _applySavedToggles() async {
    final storage = await SharedPreferences.getInstance();
    var result = profile.value;
    if (result == null) return;

    for (final preference in NotificationPreference.values) {
      final saved = storage.getBool(_toggleKey(result!, preference));
      if (saved != null) {
        result = result.copyWithPreference(preference, saved);
      }
    }
    profile.value = result;
  }

  NotificationSettingsPayload _payloadWithChange(
    UserProfile sourceProfile,
    NotificationPreference preference,
    bool value,
  ) {
    final base = NotificationSettingsPayload.fromUserProfile(
      sourceProfile,
      id: _settingsId,
    );

    switch (preference) {
      case NotificationPreference.delayEnded:
        return base.copyWith(delayEnded: value);
      case NotificationPreference.dayBefore:
        return base.copyWith(dayBefore: value);
      case NotificationPreference.balanceEnough:
        return base.copyWith(balanceEnough: value);
      case NotificationPreference.transactionSuccess:
        return base.copyWith(transactionSuccess: value);
    }
  }

  @override
  void onInit() {
    super.onInit();
    load();
  }

  Future<void> fetchNotificationSettings() async {
    final current = profile.value;
    if (current == null) return;

    isSyncingSettings.value = true;
    try {
      final res = await _settingsRepo.getNotificationSettings();
      res.fold(
        (failure) {
          debugPrint(
            '⚠️ [Settings] gagal GET /api/settings: ${failure.message}',
          );
        },
        (remoteSettings) {
          if (remoteSettings == null) return;
          final parsed = remoteSettings as NotificationSettingsPayload;
          if (parsed.id != null && parsed.id!.trim().isNotEmpty) {
            _settingsId = parsed.id!.trim();
          }
          profile.value = _applySettingsToProfile(
            profile.value ?? current,
            parsed,
          );
        },
      );
    } finally {
      isSyncingSettings.value = false;
    }
  }

  /// Data akun hanya boleh diminta kalau token login tersimpan.
  bool get _isLoggedIn {
    final token = Get.find<SharedPreferences>().getString(AppConstants.tokenKey);
    return token != null && token.trim().isNotEmpty;
  }

  Future<void> load() async {
    // Belum login: jangan panggil server (401 akan melempar user ke Login).
    if (!_isLoggedIn) {
      profile.value = null;
      isLoading.value = false;
      return;
    }

    isLoading.value = true;
    errorMessage.value = null;

    try {
      final result = await _getProfile(const NoParams());
      UserProfile? loadedProfile;

      result.fold(
        (failure) => errorMessage.value = failure.message,
        (data) => loadedProfile = data,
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

      final serverName = loadedProfile!.name.trim();
      final serverPhoto = loadedProfile!.photoUrl?.trim();

      profile.value = loadedProfile!.copyWith(
        name: serverName.isNotEmpty ? serverName : savedName,
        photoUrl: serverPhoto != null && serverPhoto.isNotEmpty
            ? serverPhoto
            : savedAvatarPath,
      );

      await _applySavedToggles();
      await fetchNotificationSettings();
      await _applySavedToggles();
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

    final previousValue = current.isEnabled(preference);
    final updatedProfile = current.copyWithPreference(preference, value);
    profile.value = updatedProfile;
    await _saveToggle(current, preference, value);

    final payload = _payloadWithChange(updatedProfile, preference, value);
    isSyncingSettings.value = true;

    try {
      String? errorMsg;

      if (_settingsId != null && _settingsId!.trim().isNotEmpty) {
        final putRes = await _settingsRepo.updateNotificationSettings(
          _settingsId!.trim(),
          payload,
        );
        putRes.fold((failure) => errorMsg = failure.message, (_) {});
      } else {
        final Either<Failure, NotificationSettingsPayload> postRes =
            await _settingsRepo.createNotificationSettings(payload);
        postRes.fold((failure) => errorMsg = failure.message, (rawCreated) {
          final created = rawCreated as NotificationSettingsPayload;
          final id = created.id?.trim();
          if (id != null && id.isNotEmpty) {
            _settingsId = id;
          }
          profile.value = _applySettingsToProfile(
            profile.value ?? updatedProfile,
            created,
          );
        });
      }

      // Balasan server bisa berisi nilai lama.
      await _applySavedToggles();

      if (errorMsg != null) {
        profile.value = profile.value?.copyWithPreference(
          preference,
          previousValue,
        );
        await _saveToggle(current, preference, previousValue);
        AppToast.error(errorMsg!);
      }
    } finally {
      isSyncingSettings.value = false;
    }
  }

  /// Memperbarui profil penuh (`PUT /api/users/{id}`).
  Future<bool> saveProfile({
    required String name,
    String? occupation,
    String? phoneNumber,
  }) async {
    final trimmedName = name.trim();
    if (trimmedName.isEmpty) {
      AppToast.error('Nama tidak boleh kosong.');
      return false;
    }
    if (trimmedName.length > 30) {
      AppToast.error('Nama maksimal 30 karakter.');
      return false;
    }

    final current = profile.value;
    if (current == null) {
      AppToast.error('Profil belum dimuat.');
      return false;
    }

    if (isSavingProfile.value) return false;
    isSavingProfile.value = true;

    try {
      final cleanOccupation = occupation?.trim();
      final cleanPhone = phoneNumber?.trim();

      if (onPutProfile != null && current.id.trim().isNotEmpty) {
        final result = await onPutProfile!(
          UpdateUserProfileParams(
            userId: current.id.trim(),
            name: trimmedName,
            occupation: cleanOccupation,
            phoneNumber: cleanPhone,
          ),
        );

        UserProfile? updatedFromApi;
        String? apiError;

        result.fold(
          (failure) => apiError = failure.message,
          (data) => updatedFromApi = data,
        );

        if (apiError != null) {
          AppToast.error(apiError!);
          return false;
        }

        if (updatedFromApi != null) {
          _remotePhotoUrl = updatedFromApi!.photoUrl ?? _remotePhotoUrl;
        }
      }

      final preferences = await SharedPreferences.getInstance();
      await preferences.setString(_displayNameKey(current), trimmedName);

      profile.value = current.copyWith(
        name: trimmedName,
        occupation: cleanOccupation ?? current.occupation,
        phoneNumber: cleanPhone ?? current.phoneNumber,
      );

      AppToast.success('Profil berhasil diperbarui');
      return true;
    } catch (e) {
      AppToast.error('Gagal menyimpan profil: $e');
      return false;
    } finally {
      isSavingProfile.value = false;
    }
  }

  /// Memilih & mengunggah foto profil (`PATCH /api/users/{id}`).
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

      final savedFile = await File(croppedFile.path)
          .copy('${avatarDirectory.path}${Platform.pathSeparator}$fileName');

      if (onPatchProfile != null && current.id.trim().isNotEmpty) {
        final patchResult = await onPatchProfile!(
          PatchUserProfileParams(
            userId: current.id.trim(),
            name: current.name.length <= 30 ? current.name : null,
            avatarFilePath: savedFile.path,
          ),
        );

        String? patchError;
        UserProfile? patchedUser;
        patchResult.fold(
          (failure) => patchError = failure.message,
          (data) => patchedUser = data,
        );

        if (patchError != null) {
          await _deleteLocalAvatarFile(savedFile.path);
          AppToast.error(patchError!);
          return;
        }

        if (patchedUser?.photoUrl != null &&
            patchedUser!.photoUrl!.trim().isNotEmpty) {
          _remotePhotoUrl = patchedUser!.photoUrl!.trim();
        }
      }

      final preferences = await SharedPreferences.getInstance();
      final key = _avatarPathKey(current);
      final oldPath = preferences.getString(key);

      final isSaved = await preferences.setString(key, savedFile.path);
      if (!isSaved) {
        await _deleteLocalAvatarFile(savedFile.path);
        throw StateError('Path foto gagal disimpan.');
      }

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

  /// Menghapus foto profil (`DELETE /api/users/avatar`).
  Future<void> deleteAvatar() async {
    final current = profile.value;
    if (current == null) return;

    try {
      isUploadingPhoto.value = true;

      if (onDeleteAvatar != null) {
        final deleteResult = await onDeleteAvatar!();
        String? deleteError;
        UserProfile? updatedUser;

        deleteResult.fold(
          (failure) => deleteError = failure.message,
          (data) => updatedUser = data,
        );

        if (deleteError != null) {
          AppToast.error(deleteError!);
          return;
        }

        _remotePhotoUrl = updatedUser?.photoUrl;
      } else {
        _remotePhotoUrl = null;
      }

      final preferences = await SharedPreferences.getInstance();
      final key = _avatarPathKey(current);
      final savedPath = preferences.getString(key);

      await preferences.remove(key);

      profile.value = UserProfile(
        id: current.id,
        name: current.name,
        email: current.email,
        occupation: current.occupation,
        phoneNumber: current.phoneNumber,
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

  /// Memperbarui nama saja (`PATCH /api/users/{id}`).
  Future<void> updateName(String newName) async {
    final trimmed = newName.trim();
    if (trimmed.isEmpty) return;

    final current = profile.value;
    if (current == null) {
      AppToast.error('Profil belum dimuat.');
      return;
    }

    if (trimmed.length > 30) {
      AppToast.error('Nama maksimal 30 karakter.');
      return;
    }

    try {
      if (onPatchProfile != null && current.id.trim().isNotEmpty) {
        final patchResult = await onPatchProfile!(
          PatchUserProfileParams(userId: current.id.trim(), name: trimmed),
        );

        String? patchError;
        patchResult.fold((failure) => patchError = failure.message, (_) {});

        if (patchError != null) {
          AppToast.error(patchError!);
          return;
        }
      }

      final preferences = await SharedPreferences.getInstance();
      await preferences.setString(_displayNameKey(current), trimmed);

      profile.value = current.copyWith(name: trimmed);
      AppToast.success('Nama berhasil diperbarui');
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