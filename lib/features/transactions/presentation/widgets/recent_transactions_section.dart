import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/formatter.dart';
import '../../domain/entities/recent_transaction.dart';

class RecentTransactionsSection extends StatelessWidget {
  const RecentTransactionsSection({
    super.key,
    required this.items,
    required this.isLoading,
    this.errorMessage,
    this.onRetry,
    this.onSeeAll,
  });

  final List<RecentTransaction> items;
  final bool isLoading;
  final String? errorMessage;
  final VoidCallback? onRetry;
  final VoidCallback? onSeeAll;

  List<RecentTransaction> _sortedLatestFirst() {
    final indexed = [
      for (var i = 0; i < items.length; i++) (index: i, item: items[i]),
    ];

    indexed.sort((a, b) {
      final dateA = a.item.date;
      final dateB = b.item.date;

      if (dateA != null && dateB != null) {
        final byDate = dateB.compareTo(dateA);
        if (byDate != 0) return byDate;
      } else if (dateA == null && dateB != null) {
        return 1;
      } else if (dateA != null && dateB == null) {
        return -1;
      }

      // Jika tanggal sama atau null, item di indeks lebih besar dianggap lebih baru.
      return b.index.compareTo(a.index);
    });

    return [for (final entry in indexed) entry.item];
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            const Expanded(
              child: Text(
                'Transaksi terbaru',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
            TextButton(
              onPressed: onSeeAll,
              style: TextButton.styleFrom(
                padding: EdgeInsets.zero,
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                foregroundColor: AppColors.primary,
              ),
              child: const Text(
                'Lihat semua',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        _body(),
      ],
    );
  }

  Widget _body() {
    if (isLoading && items.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 16),
        child: Center(
          child: SizedBox(
            width: 22,
            height: 22,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: AppColors.primary,
            ),
          ),
        ),
      );
    }

    if (errorMessage != null && items.isEmpty) {
      return Column(
        children: [
          Text(
            errorMessage!,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
          ),
          TextButton(
            onPressed: onRetry,
            style: TextButton.styleFrom(foregroundColor: AppColors.primary),
            child: const Text('Coba lagi'),
          ),
        ],
      );
    }

    if (items.isEmpty) {
      return const Text(
        'Belum ada transaksi.',
        style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
      );
    }

    final sortedItems = _sortedLatestFirst();

    return Column(
      children: [
        for (var i = 0; i < sortedItems.length; i++) ...[
          if (i > 0) const SizedBox(height: 12),
          _TransactionTile(item: sortedItems[i]),
        ],
      ],
    );
  }
}

class _TransactionTile extends StatelessWidget {
  const _TransactionTile({required this.item});

  final RecentTransaction item;

  @override
  Widget build(BuildContext context) {
    final isIncome = item.type == TransactionType.income;
    final initial = item.title.isEmpty ? '?' : item.title[0].toUpperCase();

    // Nama kategori belum dikirim API, jadi sementara tampilkan tanggal.
    final subtitle = (item.category != null && item.category!.isNotEmpty)
        ? item.category
        : (item.date != null ? Formatter.shortDate(item.date!) : null);

    return Row(
      children: [
        Container(
          width: 32,
          height: 32,
          alignment: Alignment.center,
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            color: AppColors.primarySoft,
          ),
          child: isIncome
              ? const Icon(Icons.add, size: 16, color: AppColors.primary)
              : Text(
                  initial,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: AppColors.primary,
                  ),
                ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                item.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              if (subtitle != null)
                Text(
                  subtitle,
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.textSecondary,
                  ),
                ),
            ],
          ),
        ),
        Text(
          Formatter.rupiahSigned(item.amount, income: isIncome),
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w800,
            color: isIncome ? AppColors.success : AppColors.error,
          ),
        ),
      ],
    );
  }
}