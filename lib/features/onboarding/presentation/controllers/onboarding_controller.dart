import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../routes/app_routes.dart';
import '../../data/datasources/onboarding_local_datasource.dart';
import '../widgets/onboarding_content.dart';

class OnboardingController extends GetxController {
  OnboardingController(this._local);

  final OnboardingLocalDataSource _local;

  final pageController = PageController();
  final index = 0.obs;

  int get pageCount => onboardingPages.length;
  bool get isLast => index.value == pageCount - 1;

  void onPageChanged(int i) => index.value = i;

  Future<void> next() async {
    if (isLast) {
      await finish();
      return;
    }
    await pageController.nextPage(
      duration: const Duration(milliseconds: 550),
      curve: Curves.easeInOutCubic,
    );
  }

  Future<void> finish() async {
    await _local.complete();
    // Sesuaikan tujuan dengan rute awal setelah onboarding (login / register).
    Get.offAllNamed(AppRoutes.login);
  }

  @override
  void onClose() {
    pageController.dispose();
    super.onClose();
  }
}
