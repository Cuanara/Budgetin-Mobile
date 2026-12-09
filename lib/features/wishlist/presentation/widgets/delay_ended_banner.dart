import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';

class DelayEndedBanner extends StatelessWidget {
  const DelayEndedBanner({
    super.key,
    required this.count,
    required this.onView,
    this.singleName,
  });

  /// Jumlah wishlist yang menunggu keputusan.
  final int count;

  /// Nama wishlist kalau hanya ada satu.
  final String? singleName;
  final VoidCallback onView;

  @override
  Widget build(BuildContext context) {
    final text = (count == 1 && singleName != null)
        ? '"$singleName" sudah melalui masa tunda, apakah kamu masih menginginkannya?'
        : 'Beberapa wishlist-mu sudah melalui masa tunda, apakah kamu masih menginginkannya?';

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.danger,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'MASA TUNDA BERAKHIR',
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.5,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            text,
            style: const TextStyle(
              fontSize: 15,
              height: 1.3,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 14),
          SizedBox(
            height: 44,
            child: ElevatedButton(
              onPressed: onView,
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: AppColors.textPrimary,
                elevation: 0,
                shape: const StadiumBorder(),
              ),
              child: const Text(
                'Lihat Wishlist',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
              ),
            ),
          ),
        ],
      ),
    );
  }
}