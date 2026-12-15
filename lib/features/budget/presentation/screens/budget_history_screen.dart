// lib/features/budget/presentation/screens/budget_history_screen.dart

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/formatter.dart';
import '../../../../shared/widgets/app_page_header.dart';
import '../../../notification/presentation/widgets/notification_bell.dart';
import '../../../profile/presentation/widgets/account_menu_button.dart';
import '../../domain/entities/rollover.dart';
import '../controllers/budget_rollover_controller.dart';

class BudgetHistoryScreen extends StatefulWidget {
  const BudgetHistoryScreen({super.key});

  @override
  State<BudgetHistoryScreen> createState() => _BudgetHistoryScreenState();
}

class _BudgetHistoryScreenState extends State<BudgetHistoryScreen> {
  static const double _maxWidth = 480;

  final c = Get.find<BudgetRolloverController>();

  @override
  void initState() {
    super.initState();
    c.loadHistory();
  }

  String _date(DateTime? d) {
    if (d == null) return '-';
    return '${d.day} ${monthName(d.month)} ${d.year}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [AppColors.mint, Colors.white],
            stops: [0, 0.4],
          ),
        ),
        child: SafeArea(
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: _maxWidth),
              child: Obx(() {
                final items = c.history.toList();

                return RefreshIndicator(
                  color: AppColors.primary,
                  onRefresh: c.loadHistory,
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                    children: [
                      AppPageHeader(
                        date: Formatter.longDate(DateTime.now()),
                        title: 'Riwayat Alokasi Budget',
                        titleIcon: Icons.history,
                        titleMaxLines: 2,
                        actions: const [
                          NotificationBell(size: 40),
                          AccountMenuButton(size: 40),
                        ],
                        backLabel: 'Budget',
                      ),
                      const SizedBox(height: 16),
                      if (c.isHistoryLoading.value && items.isEmpty)
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 48),
                          child: Center(
                            child: CircularProgressIndicator(
                              color: AppColors.primary,
                            ),
                          ),
                        )
                      else if (c.historyError.value != null && items.isEmpty)
                        _Message(
                          text: c.historyError.value!,
                          actionLabel: 'Coba lagi',
                          onAction: c.loadHistory,
                        )
                      else if (items.isEmpty)
                        const _Message(
                          text: 'Belum ada riwayat alokasi sisa budget.',
                        )
                      else
                        for (final item in items)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 14),
                            child: _HistoryCard(
                              item: item,
                              allocatedOn: _date(item.allocatedAt),
                            ),
                          ),
                    ],
                  ),
                );
              }),
            ),
          ),
        ),
      ),
    );
  }
}

class _HistoryCard extends StatelessWidget {
  const _HistoryCard({required this.item, required this.allocatedOn});

  final RolloverHistoryItem item;
  final String allocatedOn;

  @override
  Widget build(BuildContext context) {
    final month = monthName(item.month);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: const [
          BoxShadow(
            color: Color(0x14000000),
            blurRadius: 12,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Budget Bulan $month',
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            'Dialokasikan pada $allocatedOn',
            style: const TextStyle(
              fontSize: 12,
              color: AppColors.textSecondary,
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
              'Dialokasikan ke : ${item.destinationLabel}',
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppColors.primary,
              ),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            Formatter.rupiah(item.amount, dot: true),
            style: const TextStyle(
              fontSize: 35,
              fontWeight: FontWeight.w800,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Total pemasukan bulan $month :\n'
            '${Formatter.rupiah(item.totalIncome, dot: true)}',
            style: const TextStyle(
              fontSize: 12,
              height: 1.35,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            'Terpakai : ${Formatter.rupiah(item.totalUsed, dot: true)}',
            style: const TextStyle(
              fontSize: 12,
              color: AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}

class _Message extends StatelessWidget {
  const _Message({required this.text, this.actionLabel, this.onAction});

  final String text;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 48),
      child: Column(
        children: [
          Text(
            text,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 13,
              color: AppColors.textSecondary,
            ),
          ),
          if (actionLabel != null)
            TextButton(
              onPressed: onAction,
              style: TextButton.styleFrom(foregroundColor: AppColors.primary),
              child: Text(actionLabel!),
            ),
        ],
      ),
    );
  }
}