import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../core/errors/failure.dart';
import '../../../../routes/app_routes.dart';
import '../../../../shared/widgets/app_toast.dart';
import '../../domain/usecases/resend_otp_usecase.dart';
import '../../domain/usecases/verify_otp_usecase.dart';

class VerifyEmailController extends GetxController {
  VerifyEmailController({
    required this.verifyOtpUseCase,
    required this.resendOtpUseCase,
  });

  final VerifyOtpUseCase verifyOtpUseCase;
  final ResendOtpUseCase resendOtpUseCase;

  static const resendCooldown = 60;

  late final String email;

  final isLoading = false.obs;
  final isResending = false.obs;
  final errorMessage = RxnString();
  final secondsLeft = resendCooldown.obs;

  Timer? _timer;

  @override
  void onInit() {
    super.onInit();
    email = (Get.arguments as String?) ?? '';
    _startCooldown();
  }

  void _startCooldown() {
    _timer?.cancel();
    secondsLeft.value = resendCooldown;

    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (secondsLeft.value <= 1) {
        secondsLeft.value = 0;
        timer.cancel();
      } else {
        secondsLeft.value--;
      }
    });
  }

  bool get canResend => secondsLeft.value == 0 && !isResending.value;

  Future<void> verify(String otp) async {
    errorMessage.value = null;

    if (otp.length < 6) {
      const msg = 'Masukkan 6 digit kode OTP.';
      errorMessage.value = msg;
      AppToast.info(msg);
      return;
    }

    isLoading.value = true;

    final result = await verifyOtpUseCase(
      VerifyOtpParams(email: email, otp: otp),
    );

    isLoading.value = false;

    result.fold(
      (failure) {
        final String msg;
        if (failure is ServerFailure && failure.statusCode == 429) {
          msg = 'Terlalu banyak percobaan. Minta kode baru.';
        } else {
          msg = failure.message;
        }
        errorMessage.value = msg;
        AppToast.error(msg);
      },
      (_) {
        // Setelah OTP berhasil, tampilkan halaman Verifikasi Berhasil.
        Get.offAllNamed(AppRoutes.verifyEmailSuccess);
      },
    );
  }

  Future<void> resend() async {
    if (!canResend) return;

    errorMessage.value = null;
    isResending.value = true;

    final result = await resendOtpUseCase(email);

    isResending.value = false;

    result.fold(
      (failure) {
        final String msg;
        if (failure is ServerFailure && failure.statusCode == 429) {
          msg = 'Terlalu cepat. Tunggu sebentar lalu coba lagi.';
        } else {
          msg = failure.message;
        }
        errorMessage.value = msg;
        AppToast.error(msg);
      },
      (_) {
        AppToast.success('Kode OTP baru telah dikirim.');
        _startCooldown();
      },
    );
  }

  @override
  void onClose() {
    _timer?.cancel();
    super.onClose();
  }
}