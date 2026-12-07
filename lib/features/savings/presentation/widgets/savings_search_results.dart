import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../domain/entities/savings_target.dart';
import 'savings_rows.dart';
import 'savings_wishlist_item_card.dart';

/// Hasil pencarian: item wishlist yang cocok tampil langsung sebagai kartunya
/// (bukan grup "Wishlist"), target biasa tampil sebagai baris.
class SavingsSearchResults extends StatelessWidget {
  const SavingsSearchResults({
    super.key,
    required this.query,
    required this.results,
    required this.onOpenLink,
  });

  final String query;
  final List<SavingsTarget> results;
  final ValueChanged<SavingsTarget> onOpenLink;

  @override
  Widget build(BuildContext context) {
    if (results.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 16),
        child: Column(
          children: [
            const Icon(
              Icons.search_off,
              size: 40,
              color: AppColors.textSecondary,
            ),
            const SizedBox(height: 12),
            Text(
              'Tidak ada target dengan kata "$query".',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
            ),
          ],
        ),
      );
    }

    final goals = results.where((t) => !t.isWishlist).toList();
    final wishlist = results.where((t) => t.isWishlist).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          '${results.length} hasil untuk "$query"',
          style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
        ),
        const SizedBox(height: 10),
        if (goals.isNotEmpty) ...[
          Container(
            decoration: savingsCardDecoration(),
            child: Column(
              children: [
                for (var i = 0; i < goals.length; i++) ...[
                  if (i > 0)
                    const Divider(height: 1, color: AppColors.inputBorder),
                  SavingsGoalRow(target: goals[i], icon: savingsGoalIcon(i)),
                ],
              ],
            ),
          ),
          const SizedBox(height: 10),
        ],
        for (final w in wishlist) ...[
          SavingsWishlistItemCard(item: w, onOpenLink: () => onOpenLink(w)),
          const SizedBox(height: 10),
        ],
      ],
    );
  }
}