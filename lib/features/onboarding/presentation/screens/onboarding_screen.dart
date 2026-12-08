import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../shared/widgets/brand_logo.dart';
import '../controllers/onboarding_controller.dart';
import '../widgets/onboarding_content.dart';

// TODO: pindahkan ke AppColors kalau dipakai di tempat lain.
const _pinkTop = Color(0xFFFFE9E2);

class OnboardingScreen extends GetView<OnboardingController> {
  const OnboardingScreen({super.key});

  static const double _maxWidth = 480;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Obx(() {
        final last = controller.isLast;

        return AnimatedContainer(
          duration: const Duration(milliseconds: 350),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [last ? _pinkTop : AppColors.mint, Colors.white],
              stops: const [0, 0.45],
            ),
          ),
          child: SafeArea(
            child: Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: _maxWidth),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          const BrandLogo(),
                          const Spacer(),
                          if (!last)
                            TextButton(
                              onPressed: controller.finish,
                              style: TextButton.styleFrom(
                                foregroundColor: AppColors.textPrimary,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                ),
                                minimumSize: Size.zero,
                                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              ),
                              child: const Text(
                                'Lewati',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 50),
                      Expanded(
                        child: PageView.builder(
                          clipBehavior: Clip.none,
                          controller: controller.pageController,
                          onPageChanged: controller.onPageChanged,
                          itemCount: onboardingPages.length,
                          itemBuilder: (_, i) => AnimatedBuilder(
                            animation: controller.pageController,
                            builder: (context, child) {
                              double page = controller.index.value.toDouble();
                              if (controller.pageController.hasClients &&
                                  controller
                                      .pageController
                                      .position
                                      .haveDimensions) {
                                page = controller.pageController.page ?? page;
                              }

                              // 0 = halaman ini sedang di tengah, 1 = sudah sepenuhnya di sisi
                              final delta = (page - i).abs().clamp(0.0, 1.0);

                              return Opacity(
                                opacity: 1 - (delta * 0.6),
                                child: Transform.scale(
                                  scale: 1 - (delta * 0.06),
                                  child: child,
                                ),
                              );
                            },
                            child: OnboardingContent(data: onboardingPages[i]),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          _Dots(
                            count: controller.pageCount,
                            current: controller.index.value,
                          ),
                          const Spacer(),
                          ElevatedButton(
                            onPressed: controller.next,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.primary,
                              foregroundColor: Colors.white,
                              elevation: 0,
                              shape: const StadiumBorder(),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 22,
                                vertical: 14,
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  last ? 'Mulai Sekarang' : 'Lanjut',
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                if (!last) ...[
                                  const SizedBox(width: 6),
                                  const Icon(Icons.arrow_forward, size: 14),
                                ],
                              ],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      }),
    );
  }
}

class _Dots extends StatelessWidget {
  const _Dots({required this.count, required this.current});

  final int count;
  final int current;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (var i = 0; i < count; i++)
          AnimatedContainer(
            duration: const Duration(milliseconds: 250),
            margin: const EdgeInsets.only(right: 6),
            width: i == current ? 22 : 6,
            height: 6,
            decoration: BoxDecoration(
              color: i == current ? AppColors.primary : AppColors.divider,
              borderRadius: BorderRadius.circular(3),
            ),
          ),
      ],
    );
  }
}
