import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/formatter.dart';
import '../../../../core/utils/money_utils.dart';
import '../../domain/entities/budget_category.dart';

class BudgetCategoryCard extends StatelessWidget {
  const BudgetCategoryCard({
    super.key,
    required this.category,
    required this.allocation,
    required this.onDelete,
  });

  final BudgetCategory category;
  final int allocation;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final initial = category.name.isEmpty ? '?' : category.name[0].toUpperCase();
    final progress =
        allocation <= 0 ? 0.0 : (category.spent / allocation).clamp(0.0, 1.0);
    final over = allocation > 0 && category.spent >= allocation;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0F000000),
            blurRadius: 10,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 28,
                height: 28,
                alignment: Alignment.center,
                decoration: const BoxDecoration(
                  color: AppColors.primarySoft,
                  shape: BoxShape.circle,
                ),
                child: Text(
                  initial,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: AppColors.primary,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  category.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              InkWell(
                onTap: onDelete,
                borderRadius: BorderRadius.circular(8),
                child: const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                  child: Text(
                    'Hapus',
                    style: TextStyle(
                      fontSize: 11,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            'Alokasi ${Formatter.rupiah(allocation, dot: true)} · ${category.percent}%',
            style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 8,
              backgroundColor: AppColors.primarySoft,
              valueColor: AlwaysStoppedAnimation(
                over ? AppColors.expense : AppColors.success,
              ),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Terpakai ${compactRupiah(category.spent)}',
            style: TextStyle(
              fontSize: 11,
              fontWeight: over ? FontWeight.w700 : FontWeight.w400,
              color: over ? AppColors.expense : AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}