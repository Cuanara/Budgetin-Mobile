import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/formatter.dart';
import '../../domain/entities/savings_target.dart';

const _goalIcons = <IconData>[
  Icons.shield_outlined,
  Icons.near_me_outlined,
  Icons.school_outlined,
  Icons.card_giftcard_outlined,
  Icons.beach_access_outlined,
  Icons.laptop_mac_outlined,
  Icons.flag_outlined,
  Icons.savings_outlined,
];

IconData savingsGoalIcon(int index) => _goalIcons[index % _goalIcons.length];

/// Pilih ikon otomatis sesuai kata kunci di nama target.
IconData savingsGoalIconForName(String name, {int fallbackIndex = 0}) {
  final n = name.toLowerCase();

  // Keamanan & kesehatan
  if (n.contains('darurat') || n.contains('aman') || n.contains('asuransi')) {
    return Icons.shield_outlined;
  }
  if (n.contains('sehat') || n.contains('medis') || n.contains('obat') || n.contains('rumah sakit')) {
    return Icons.medical_services_outlined;
  }

  // Liburan & jalan-jalan
  if (n.contains('liburan') || n.contains('bali') || n.contains('travel') || n.contains('dufan') || n.contains('wisata') || n.contains('jalan')) {
    return Icons.near_me_outlined;
  }
  if (n.contains('pantai') || n.contains('beach')) {
    return Icons.beach_access_outlined;
  }
  if (n.contains('pesawat') || n.contains('tiket') || n.contains('terbang') || n.contains('trip')) {
    return Icons.flight_takeoff_outlined;
  }

  // Pendidikan & buku
  if (n.contains('pendidikan') || n.contains('kuliah') || n.contains('sekolah') || n.contains('kursus') || n.contains('les')) {
    return Icons.school_outlined;
  }
  if (n.contains('buku') || n.contains('novel')) {
    return Icons.menu_book_outlined;
  }

  // Hadiah & acara
  if (n.contains('hadiah') || n.contains('kado') || n.contains('ulang tahun') || n.contains('ultah') || n.contains('nikah')) {
    return Icons.card_giftcard_outlined;
  }

  // Gadget & elektronik
  if (n.contains('laptop') || n.contains('komputer') || n.contains('pc') || n.contains('macbook')) {
    return Icons.laptop_mac_outlined;
  }
  if (n.contains('hp') || n.contains('handphone') || n.contains('iphone') || n.contains('gadget')) {
    return Icons.smartphone_outlined;
  }
  if (n.contains('kamera') || n.contains('foto')) {
    return Icons.camera_alt_outlined;
  }
  if (n.contains('game') || n.contains('ps') || n.contains('console')) {
    return Icons.sports_esports_outlined;
  }

  // Kendaraan & rumah
  if (n.contains('motor') || n.contains('sepeda motor')) {
    return Icons.two_wheeler_outlined;
  }
  if (n.contains('mobil')) {
    return Icons.directions_car_outlined;
  }
  if (n.contains('rumah') || n.contains('kost') || n.contains('kontrakan') || n.contains('renovasi')) {
    return Icons.home_outlined;
  }

  // Belanja & fashion
  if (n.contains('baju') || n.contains('sepatu') || n.contains('tas') || n.contains('belanja') || n.contains('shop')) {
    return Icons.shopping_bag_outlined;
  }

  // Ibadah & sedekah
  if (n.contains('umrah') || n.contains('haji') || n.contains('qurban') || n.contains('kurban') || n.contains('ibadah')) {
    return Icons.mosque_outlined;
  }

  return savingsGoalIcon(fallbackIndex);
}

BoxDecoration savingsCardDecoration() => BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      boxShadow: const [
        BoxShadow(
          color: Color(0x0F000000),
          blurRadius: 10,
          offset: Offset(0, 2),
        ),
      ],
    );

class SavingsIconBox extends StatelessWidget {
  const SavingsIconBox(this.icon, {super.key});

  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 36,
      height: 36,
      decoration: BoxDecoration(
        color: AppColors.primarySoft,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Icon(icon, size: 18, color: AppColors.primary),
    );
  }
}

/// Kartu "Total tabungan" + badge "N target aktif".
class SavingsTotalCard extends StatelessWidget {
  const SavingsTotalCard({
    super.key,
    required this.total,
    required this.activeCount,
  });

  final int total;
  final int activeCount;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: savingsCardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Total tabungan',
            style: TextStyle(fontSize: 11, color: AppColors.textSecondary),
          ),
          const SizedBox(height: 4),
          Text(
            Formatter.rupiah(total, dot: true),
            style: const TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: AppColors.primarySoft,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              '$activeCount target aktif',
              style: const TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w700,
                color: AppColors.primary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class SavingsGoalRow extends StatelessWidget {
  const SavingsGoalRow({
    super.key,
    required this.target,
    this.icon,
    this.fallbackIndex = 0,
  });

  final SavingsTarget target;
  final IconData? icon;
  final int fallbackIndex;

  @override
  Widget build(BuildContext context) {
    final isDone = target.hasTarget && target.isFunded;
    final resolvedIcon =
        icon ?? savingsGoalIconForName(target.name, fallbackIndex: fallbackIndex);

    return Padding(
      padding: const EdgeInsets.all(14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SavingsIconBox(resolvedIcon),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        target.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                    if (target.hasTarget) ...[
                      const SizedBox(width: 8),
                      Text(
                        '${target.percent}%',
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.primarySoft,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          isDone ? '✓Tercapai' : 'Berjalan',
                          style: const TextStyle(
                            fontSize: 9,
                            fontWeight: FontWeight.w700,
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  target.hasTarget
                      ? '${Formatter.rupiah(target.saved, dot: true)} dari ${Formatter.rupiah(target.target!, dot: true)}'
                      : '${Formatter.rupiah(target.saved, dot: true)} terkumpul',
                  style: const TextStyle(
                    fontSize: 10,
                    color: AppColors.textSecondary,
                  ),
                ),
                if (target.hasTarget) ...[
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: LinearProgressIndicator(
                      value: target.progress,
                      minHeight: 6,
                      backgroundColor: AppColors.primarySoft,
                      valueColor: const AlwaysStoppedAnimation(AppColors.success),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}