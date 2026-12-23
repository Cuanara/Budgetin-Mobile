import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../core/errors/failure.dart';
import '../../../../core/session/session_password.dart'; // BARU
import '../../../../core/usecase/usecase.dart';
import '../../../../routes/app_routes.dart';
import '../../../../shared/widgets/app_toast.dart';
import '../../data/datasources/google_auth_service.dart';
import '../../domain/usecases/forgot_password_usecase.dart';
import '../../domain/usecases/login_google_usecase.dart';
import '../../domain/usecases/login_usecase.dart';
import '../../domain/usecases/logout_usecase.dart';
import '../../domain/usecases/register_usecase.dart';
import '../../domain/usecases/reset_password_usecase.dart';

class AuthController extends GetxController {
  AuthController({
    required this.loginUseCase,
    required this.loginGoogleUseCase,
    required this.registerUseCase,
    required this.logoutUseCase,
    required this.forgotPasswordUseCase,
    required this.resetPasswordUseCase,
    required this.googleAuth,
    this.onAuthenticated,
  });

  final LoginUseCase loginUseCase;
  final LoginGoogleUseCase loginGoogleUseCase;
  final RegisterUseCase registerUseCase;
  final LogoutUseCase logoutUseCase;
  final ForgotPasswordUseCase forgotPasswordUseCase;
  final ResetPasswordUseCase resetPasswordUseCase;
  final GoogleAuthService googleAuth;

  /// Hook opsional yang dipanggil setelah login email/Google berhasil
  /// (misalnya untuk mengirim FCM token ke `/api/users/token-device`).
  final Future<void> Function()? onAuthenticated;

  final isLoading = false.obs;
  final isGoogleLoading = false.obs;
  final isForgotPasswordLoading = false.obs;
  final isResetPasswordLoading = false.obs;

  final errorMessage = RxnString();
  final fieldErrors = <String, String>{}.obs;

  void _reset() {
    errorMessage.value = null;
    fieldErrors.clear();
  }

  Future<void> _runPostAuthHook() async {
    final callback = onAuthenticated;
    if (callback == null) return;
    try {
      await callback();
    } catch (e) {
      debugPrint('Post-auth hook warning: $e');
    }
  }

  Future<void> login({
    required String email,
    required String password,
    required bool remember,
  }) async {
    _reset();

    if (email.isEmpty || password.isEmpty) {
      errorMessage.value = 'Email dan password wajib diisi.';
      return;
    }

    isLoading.value = true;

    final result = await loginUseCase(
      LoginParams(
        email: email,
        password: password,
        remember: remember,
      ),
    );

    isLoading.value = false;

    await result.fold<Future<void>>(
      (failure) async {
        final String msg;
        if (failure is ServerFailure &&
            (failure.statusCode == 401 || failure.statusCode == 422)) {
          msg = 'Email atau password salah. Coba lagi';
        } else {
          msg = failure.message;
        }
        errorMessage.value = msg;
      },
      (_) async {
        // BARU: hanya di memori, supaya kolom Password di Profil bisa dilihat
        SessionPassword.save(password);
        await _runPostAuthHook();
        Get.offAllNamed(AppRoutes.dashboard);
      },
    );
  }

  Future<void> loginWithGoogle({bool remember = true}) async {
    if (isGoogleLoading.value || isLoading.value) return;

    _reset();
    isGoogleLoading.value = true;

    try {
      final idToken = await googleAuth.getIdToken();

      final result = await loginGoogleUseCase(
        LoginGoogleParams(
          idToken: idToken,
          remember: remember,
        ),
      );

      await result.fold<Future<void>>(
        (failure) async {
          final String msg;
          if (failure is ServerFailure && failure.statusCode == 401) {
            msg = 'Token Google tidak valid atau sudah kedaluwarsa.';
          } else if (failure is ServerFailure && failure.statusCode == 403) {
            msg = 'Email akun Google belum terverifikasi.';
          } else {
            msg = failure.message;
          }
          errorMessage.value = msg;
        },
        (_) async {
          SessionPassword.clear(); // BARU: akun Google tidak memakai password
          await _runPostAuthHook();
          Get.offAllNamed(AppRoutes.dashboard);
        },
      );
    } on GoogleSignInCancelled {
      // Pengguna membatalkan pemilihan akun.
    } catch (e) {
      debugPrint('Google sign-in error: $e');
      errorMessage.value = 'Login Google gagal: $e';
    } finally {
      isGoogleLoading.value = false;
    }
  }

  Future<void> register({
    required String name,
    required String email,
    required String password,
  }) async {
    _reset();

    if (name.isEmpty || email.isEmpty || password.isEmpty) {
      errorMessage.value = 'Semua kolom wajib diisi.';
      return;
    }

    isLoading.value = true;

    final result = await registerUseCase(
      RegisterParams(
        name: name,
        email: email,
        password: password,
      ),
    );

    isLoading.value = false;

    result.fold(
      (failure) {
        if (failure is ServerFailure && failure.statusCode == 422) {
          errorMessage.value = 'Ada yang belum sesuai. Periksa lagi.';
          failure.fieldErrors?.forEach((field, messages) {
            if (messages.isNotEmpty) {
              fieldErrors[field] = messages.first;
            }
          });
        } else {
          errorMessage.value = failure.message;
        }
      },
      (_) => Get.offNamed(
        AppRoutes.verifyEmail,
        arguments: email,
      ),
    );
  }

  /// Mengirim OTP reset password ke email.
  /// Mengembalikan null jika sukses, atau pesan error jika gagal.
  Future<String?> requestPasswordReset(String email) async {
    final normalizedEmail = email.trim();

    if (normalizedEmail.isEmpty) {
      return 'Email wajib diisi.';
    }

    if (isForgotPasswordLoading.value) {
      return 'Permintaan sedang diproses.';
    }

    isForgotPasswordLoading.value = true;

    try {
      final result = await forgotPasswordUseCase(
        ForgotPasswordParams(email: normalizedEmail),
      );

      return result.fold<String?>(
        (failure) => failure.message,
        (_) {
          AppToast.success('Kode OTP reset password telah dikirim.');
          return null;
        },
      );
    } catch (e) {
      debugPrint('Forgot password error: $e');
      return 'Gagal mengirim kode OTP. Coba lagi.';
    } finally {
      isForgotPasswordLoading.value = false;
    }
  }

  /// Memverifikasi OTP dan menyimpan password baru.
  /// Mengembalikan null jika sukses, atau pesan error jika gagal.
  Future<String?> submitPasswordReset({
    required String email,
    required String otp,
    required String password,
    required String passwordConfirmation,
  }) async {
    final normalizedEmail = email.trim();
    final normalizedOtp = otp.trim();

    if (normalizedEmail.isEmpty ||
        normalizedOtp.isEmpty ||
        password.isEmpty ||
        passwordConfirmation.isEmpty) {
      return 'Semua kolom wajib diisi.';
    }

    if (password != passwordConfirmation) {
      return 'Password dan konfirmasi password tidak sama.';
    }

    if (isResetPasswordLoading.value) {
      return 'Permintaan sedang diproses.';
    }

    isResetPasswordLoading.value = true;

    try {
      final result = await resetPasswordUseCase(
        ResetPasswordParams(
          email: normalizedEmail,
          otp: normalizedOtp,
          password: password,
          passwordConfirmation: passwordConfirmation,
        ),
      );

      return result.fold<String?>(
        (failure) => failure.message,
        (_) {
          // BARU: password yang tersimpan di memori sudah tidak berlaku
          SessionPassword.clear();
          AppToast.success('Password berhasil diperbarui.');
          return null;
        },
      );
    } catch (e) {
      debugPrint('Reset password error: $e');
      return 'Gagal mereset password. Coba lagi.';
    } finally {
      isResetPasswordLoading.value = false;
    }
  }

  Future<void> logout() async {
    SessionPassword.clear(); // BARU

    await logoutUseCase(const NoParams());

    try {
      await googleAuth.signOut();
    } catch (_) {}

    Get.offAllNamed(AppRoutes.login);
  }
}