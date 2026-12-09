import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';

class BrandLogo extends StatelessWidget {
  const BrandLogo({super.key});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Image.asset(
          'assets/images/logo.png',
          height: 24,
          fit: BoxFit.contain,
          errorBuilder: (_, __, ___) => const Icon(
            Icons.account_balance_wallet_rounded,
            size: 32,
            color: AppColors.primary,
          ),
        ),
        const SizedBox(width: 6),
        Image.asset(
          'assets/images/budgetin.png',
          height: 24,
          fit: BoxFit.contain,
          errorBuilder: (_, __, ___) => const Text(
            'Budgetin',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
          ),
        ),
      ],
    );
  }
}