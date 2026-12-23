import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/date_format_id.dart';
import '../../../../core/utils/formatter.dart';
import '../../../../shared/widgets/app_page_header.dart';
import '../../../../shared/widgets/app_toast.dart';
import '../../../../shared/widgets/search_sort_bar.dart';
import '../../../notification/presentation/widgets/notification_bell.dart';
import '../../../profile/presentation/widgets/account_menu_button.dart';
import '../../domain/entities/history_transaction.dart';
import '../controllers/history_controller.dart';
import '../widgets/history_filter_dialog.dart';

class HistoryDetailScreen extends StatefulWidget {
  const HistoryDetailScreen({super.key, required this.transaction});

  final HistoryTransaction transaction;

  @override
  State<HistoryDetailScreen> createState() => _HistoryDetailScreenState();
}

class _HistoryDetailScreenState extends State<HistoryDetailScreen> {
  static const double _maxWidth = 480;

  late final HistoryController _controller;
  bool _isDeleting = false;

  @override
  void initState() {
    super.initState();
    _controller = Get.find<HistoryController>();
  }

  Future<void> _openFilter() async {
    final result = await showHistoryFilterDialog(
      context,
      categories: _controller.categories,
      from: _controller.dateFrom.value,
      to: _controller.dateTo.value,
      category: _controller.category.value,
    );

    if (result == null || !mounted) return;

    _controller.applyFilter(
      from: result.from,
      to: result.to,
      category: result.category,
    );
  }

  Future<void> _deleteTransaction() async {
    if (_isDeleting) return;

    final confirmed = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return Dialog(
          backgroundColor: Colors.white,
          insetPadding: const EdgeInsets.symmetric(horizontal: 28),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 340),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(18, 22, 18, 18),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 48,
                      height: 48,
                      decoration: const BoxDecoration(
                        color: Color(0xFFFFF0D4),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.delete_outline_rounded,
                        color: AppColors.expense,
                        size: 23,
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    'Apakah anda yakin?',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: AppColors.primary,
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Transaksi ini akan dihapus dan tidak bisa dikembalikan.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 11),
                  ),
                  const SizedBox(height: 18),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () {
                            Navigator.of(dialogContext).pop(false);
                          },
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size(0, 46),
                            foregroundColor: AppColors.primary,
                            textStyle: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                            ),
                            side: const BorderSide(color: Color(0xFFD5E7DC)),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(24),
                            ),
                          ),
                          child: const Text(
                            'Batal',
                            style: TextStyle(fontSize: 14),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: ElevatedButton(
                          onPressed: () {
                            Navigator.of(dialogContext).pop(true);
                          },
                          style: ElevatedButton.styleFrom(
                            minimumSize: const Size(0, 46),
                            backgroundColor: AppColors.expense,
                            foregroundColor: Colors.white,
                            textStyle: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                            ),
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(24),
                            ),
                          ),
                          child: const Text(
                            'Ya, hapus',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );

    if (!mounted || confirmed != true) return;

    setState(() => _isDeleting = true);

    final error = await _controller.remove(widget.transaction.id);

    if (!mounted) return;

    if (error != null) {
      setState(() => _isDeleting = false);
      AppToast.error(error);
      return;
    }

    Navigator.of(context).pop();
    AppToast.success('Transaksi "${widget.transaction.title}" dihapus');
  }

  @override
  Widget build(BuildContext context) {
    final transaction = widget.transaction;

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [AppColors.mint, Colors.white],
            stops: [0, 0.62],
          ),
        ),
        child: SafeArea(
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: _maxWidth),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                children: [
                  AppPageHeader(
                    date: Formatter.longDate(DateTime.now()),
                    title: 'Detail Transaksi',
                    titleIcon: Icons.access_time_rounded,
                    actions: const [
                      NotificationBell(size: 40),
                      AccountMenuButton(size: 40),
                    ],
                    showBackButton: true,
                    onBack: () => Navigator.of(context).maybePop(),
                  ),
                  const SizedBox(height: 12),
                  _TransactionDetailsCard(
                    transaction: transaction,
                    isDeleting: _isDeleting,
                    onDelete: _deleteTransaction,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _TransactionDetailsCard extends StatelessWidget {
  const _TransactionDetailsCard({
    required this.transaction,
    required this.isDeleting,
    required this.onDelete,
  });

  final HistoryTransaction transaction;
  final bool isDeleting;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final typeColor = transaction.isIncome
        ? AppColors.primary
        : AppColors.expense;

    final typeBackgroundColor = transaction.isIncome
        ? const Color(0xFFE8F4EC)
        : const Color(0xFFFDE9E7);

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: const [
          BoxShadow(
            color: Color(0x12000000),
            blurRadius: 14,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Rincian transaksi',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                decoration: BoxDecoration(
                  color: typeBackgroundColor,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  transaction.typeLabel,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: typeColor,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            transaction.typeLabel,
            style: TextStyle(fontSize: 10, color: typeColor),
          ),
          const SizedBox(height: 2),
          Text(
            Formatter.rupiahSigned(
              transaction.amount,
              income: transaction.isIncome,
            ),
            style: TextStyle(
              fontSize: 30,
              fontWeight: FontWeight.w600,
              color: typeColor,
            ),
          ),
          const SizedBox(height: 10),
          const Divider(height: 1, color: AppColors.inputBorder),
          _DetailRow(label: 'Judul', value: transaction.title),
          _DetailRow(label: 'Kategori', value: transaction.category),
          _DetailRow(label: 'Tanggal', value: formatDate(transaction.date)),
          _DetailRow(
            label: 'Catatan',
            value: transaction.note?.trim().isNotEmpty == true
                ? transaction.note!.trim()
                : '-',
          ),
          _DetailRow(
            label: 'Dicatat',
            value: formatDateTime(transaction.createdAt),
            last: true,
          ),
          const SizedBox(height: 12),
          Align(
            alignment: Alignment.centerRight,
            child: SizedBox(
              width: 115,
              height: 40,
              child: ElevatedButton(
                onPressed: isDeleting ? null : onDelete,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.error,
                  foregroundColor: Colors.white,
                  disabledBackgroundColor: AppColors.error.withValues(alpha: 0.6),
                  textStyle: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                  elevation: 0,
                  shape: const StadiumBorder(),
                ),
                child: isDeleting
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Text(
                        'Hapus',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.label,
    required this.value,
    this.last = false,
  });

  final String label;
  final String value;
  final bool last;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: BoxDecoration(
        border: last
            ? null
            : const Border(bottom: BorderSide(color: AppColors.inputBorder)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 84,
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.textSecondary,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.right,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: AppColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}