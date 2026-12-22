import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../core/theme/app_colors.dart';

class CircleBackButton extends StatelessWidget {
  const CircleBackButton({
    super.key,
    this.onPressed,
    this.width = 56,
    this.height = 36,
  });

  /// Kosong = Get.back()
  final VoidCallback? onPressed;

  final double width;
  final double height;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      shape: const StadiumBorder(
        side: BorderSide(color: AppColors.inputBorder),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onPressed ?? Get.back,
        customBorder: const StadiumBorder(),
        child: SizedBox(
          width: width,
          height: height,
          child: const Icon(
            Icons.arrow_back,
            size: 22,
            color: AppColors.textPrimary,
          ),
        ),
      ),
    );
  }
}