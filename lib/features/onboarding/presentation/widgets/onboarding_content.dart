import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import 'onboarding_illustrations.dart';

/// Potongan judul. [highlight] = berwarna.
class TitlePart {
  const TitlePart(this.text, {this.highlight = false});

  final String text;
  final bool highlight;
}

class OnboardingPageData {
  const OnboardingPageData({
    required this.asset,
    required this.title,
    required this.description,
    required this.highlightColor,
  });

  final String asset;
  final List<TitlePart> title;
  final String description;
  final Color highlightColor;
}

const onboardingPages = <OnboardingPageData>[
  OnboardingPageData(
    asset: 'assets/images/onboard1.png',
    title: [
      TitlePart('Catat '),
      TitlePart('Keuanganmu', highlight: true),
      TitlePart('\ndengan Mudah'),
    ],
    description:
        'Semua pemasukan dan pengeluaranmu tersimpan rapi di satu tempat, kapan pun kamu butuh.',
    highlightColor: AppColors.success,
  ),
  OnboardingPageData(
    asset: 'assets/images/onboard2.png',
    title: [TitlePart('Atur Budget\nBulananmu')],
    description:
        'Tentukan batas tiap kategori dan pantau pengeluaranmu sebelum melewati anggaran.',
    highlightColor: AppColors.success,
  ),
  OnboardingPageData(
    asset: 'assets/images/onboard3.png',
    title: [
      TitlePart('Wujudkan '),
      TitlePart('Targetmu', highlight: true),
    ],
    description:
        'Buat target tabungan, isi sedikit demi sedikit, dan lihat progresnya terus naik.',
    highlightColor: AppColors.success,
  ),
  OnboardingPageData(
    asset: 'assets/images/onboard4.png',
    title: [
      TitlePart('Belanja '),
      TitlePart('Lebih Bijak', highlight: true),
    ],
    description:
        'Tunda dulu keinginanmu. Setelah masa tunda berakhir, putuskan apakah barangnya masih kamu butuhkan.',
    highlightColor: AppColors.danger,
  ),
];

class OnboardingContent extends StatelessWidget {
  const OnboardingContent({super.key, required this.data});

  final OnboardingPageData data;

  // 1.0 = ukuran asli. Naikkan kalau mau lebih lebar.
  static const double _imageScale = 1.15;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      clipBehavior: Clip.none, // jangan potong gambar yang membesar
      physics: const NeverScrollableScrollPhysics(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: double.infinity,
            child: Transform.scale(
              scale: _imageScale,
              child: OnboardingIllustration(asset: data.asset),
            ),
          ),
          const SizedBox(height: 28), // ruang untuk gambar yang membesar
          Text.rich(
            TextSpan(
              style: const TextStyle(
                fontSize: 30,
                height: 1.2,
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
              ),
              children: [
                for (final p in data.title)
                  TextSpan(
                    text: p.text,
                    style: p.highlight
                        ? TextStyle(color: data.highlightColor)
                        : null,
                  ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            data.description,
            style: const TextStyle(
              fontSize: 14,
              height: 1.5,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}