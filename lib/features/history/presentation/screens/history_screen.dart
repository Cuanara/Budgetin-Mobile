import 'package:budgetin_mobile/core/network/dio_client.dart';
import 'package:budgetin_mobile/features/history/presentation/screens/history_detail_screen.dart';
import 'package:budgetin_mobile/shared/widgets/search_sort_bar.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/date_format_id.dart';
import '../../../../core/utils/formatter.dart';
import '../../../../shared/navigation/bottom_nav_router.dart';
import '../../../../shared/widgets/app_bottom_nav.dart';
import '../../../../shared/widgets/brand_logo.dart';
import '../../../notification/presentation/widgets/notification_bell.dart';
import '../../../profile/presentation/widgets/account_menu_button.dart';
import '../../domain/entities/history_transaction.dart';
import '../controllers/history_controller.dart';
import '../widgets/history_export_button.dart';
import '../widgets/history_filter_dialog.dart';

class HistoryScreen extends GetView<HistoryController> {
  const HistoryScreen({super.key});

  static const double _maxWidth = 480;

  Future<void> _openFilter(BuildContext context) async {
    final result = await showHistoryFilterDialog(
      context,
      categories: controller.categories,
      from: controller.dateFrom.value,
      to: controller.dateTo.value,
      category: controller.category.value,
    );

    if (result == null) return;

    controller.applyFilter(
      from: result.from,
      to: result.to,
      category: result.category,
    );
  }

  Future<void> _openDetail(
    BuildContext context,
    HistoryTransaction transaction,
  ) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => HistoryDetailScreen(transaction: transaction),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      bottomNavigationBar: AppBottomNav(
        currentIndex: 4,
        onTap: (index) => goToTab(index, current: 4),
      ),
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
          bottom: false,
          child: Obx(() {
            if (controller.isLoading.value && controller.items.isEmpty) {
              return const Center(
                child: CircularProgressIndicator(color: AppColors.primary),
              );
            }

            if (controller.errorMessage.value != null &&
                controller.items.isEmpty) {
              return Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      controller.errorMessage.value!,
                      style: const TextStyle(color: AppColors.textSecondary),
                    ),
                    TextButton(
                      onPressed: controller.load,
                      child: const Text('Coba lagi'),
                    ),
                  ],
                ),
              );
            }

            final list = controller.visible;
            final tab = controller.tab.value;
            final category = controller.category.value;
            final summary =
                '${list.length} transaksi${category != null ? ' · $category' : ''}';

            return RefreshIndicator(
              color: AppColors.primary,
              onRefresh: controller.load,
              child: Align(
                alignment: Alignment.topCenter,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: _maxWidth),
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                    children: [
                      _Header(date: Formatter.longDate(DateTime.now())),
                      const SizedBox(height: 14),
                      _SearchRow(onFilter: () => _openFilter(context)),
                      const SizedBox(height: 12),
                      Container(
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
                            // Jumlah transaksi di kiri, tombol unduh di kanan.
                            Row(
                              children: [
                                _Tag(summary, filled: true),
                                const Spacer(),
                                HistoryExportButton(
                                  dio: Get.find<DioClient>().dio,
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            _Tabs(selected: tab, onChanged: controller.setTab),
                            const SizedBox(height: 8),
                            if (list.isEmpty)
                              const Padding(
                                padding: EdgeInsets.symmetric(vertical: 40),
                                child: Text(
                                  'Belum ada transaksi.',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              )
                            else
                              for (
                                var index = 0;
                                index < list.length;
                                index++
                              ) ...[
                                if (index > 0)
                                  const Divider(
                                    height: 1,
                                    color: AppColors.inputBorder,
                                  ),
                                _Tile(
                                  item: list[index],
                                  onTap: () =>
                                      _openDetail(context, list[index]),
                                ),
                              ],
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }),
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.date});

  final String date;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Row(
          children: [
            Expanded(
              child: Align(alignment: Alignment.centerLeft, child: BrandLogo()),
            ),
            NotificationBell(size: 40),
            SizedBox(width: 8),
            AccountMenuButton(size: 40),
          ],
        ),
        const SizedBox(height: 16),
        Text(
          date,
          style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
        ),
        const SizedBox(height: 8),
        const Row(
          children: [
            Icon(
              Icons.access_time_rounded,
              size: 22,
              color: AppColors.textPrimary,
            ),
            SizedBox(width: 6),
            Text(
              'Riwayat Transaksi',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _SearchRow extends GetView<HistoryController> {
  const _SearchRow({required this.onFilter});

  final VoidCallback onFilter;

  static const Color _filterColor = Color(0xFF0B5144);

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: SearchSortBar(
            hintText: 'Cari riwayat...',
            onSearch: (value) => controller.query.value = value,
            height: 46,
          ),
        ),
        const SizedBox(width: 8),
        Obx(() {
          final hasActiveFilter = controller.hasActiveFilter;

          return Stack(
            clipBehavior: Clip.none,
            children: [
              Material(
                color: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                  side: const BorderSide(color: _filterColor),
                ),
                child: InkWell(
                  onTap: onFilter,
                  borderRadius: BorderRadius.circular(12),
                  child: const SizedBox(
                    width: 46,
                    height: 46,
                    child: Icon(Icons.tune, size: 20, color: _filterColor),
                  ),
                ),
              ),
              if (hasActiveFilter)
                Positioned(
                  top: -3,
                  right: -3,
                  child: IgnorePointer(
                    child: Container(
                      width: 10,
                      height: 10,
                      decoration: BoxDecoration(
                        color: AppColors.expense,
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 1.5),
                      ),
                    ),
                  ),
                ),
            ],
          );
        }),
      ],
    );
  }
}

class _Tabs extends StatelessWidget {
  const _Tabs({required this.selected, required this.onChanged});

  final HistoryTab selected;
  final ValueChanged<HistoryTab> onChanged;

  static const _labels = {
    HistoryTab.all: 'Semua',
    HistoryTab.income: 'Pemasukan',
    HistoryTab.expense: 'Pengeluaran',
  };

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: AppColors.fieldFill,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Row(
        children: [
          for (final entry in _labels.entries)
            Expanded(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => onChanged(entry.key),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  padding: const EdgeInsets.symmetric(vertical: 9),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: entry.key == selected
                        ? AppColors.primary
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    entry.value,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: entry.key == selected
                          ? FontWeight.w700
                          : FontWeight.w500,
                      color: entry.key == selected
                          ? Colors.white
                          : AppColors.textPrimary,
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

class _Tile extends StatelessWidget {
  const _Tile({required this.item, required this.onTap});

  final HistoryTransaction item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final titleText =
        item.title.trim().isEmpty ? 'Tanpa keterangan' : item.title.trim();
    final noteText = (item.note ?? '').trim();

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    titleText,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  Formatter.rupiahSigned(item.amount, income: item.isIncome),
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: item.isIncome
                        ? AppColors.primary
                        : AppColors.expense,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 2),
            Text(
              formatDate(item.date),
              style: const TextStyle(
                fontSize: 10,
                color: AppColors.textSecondary,
              ),
            ),
            if (noteText.isNotEmpty && noteText != titleText) ...[
              const SizedBox(height: 4),
              Text(
                noteText,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 11,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                _Tag(item.typeLabel, softGreen: true),
                _Tag(
                  HistoryController.normalizeCategory(item.category),
                  softGreen: true,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Tag extends StatelessWidget {
  const _Tag(
    this.text, {
    this.filled = false,
    this.softGreen = false,
  });

  final String text;
  final bool filled;
  final bool softGreen;

  @override
  Widget build(BuildContext context) {
    final backgroundColor = softGreen
        ? const Color(0xFFEAF4EE)
        : (filled ? AppColors.fieldFill : Colors.white);
    final borderColor = softGreen
        ? const Color(0xFFEAF4EE)
        : AppColors.inputBorder;
    final textColor = softGreen
        ? const Color(0xFF164D39)
        : AppColors.textPrimary;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: borderColor),
      ),
      child: Text(
        text,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: textColor,
        ),
      ),
    );
  }
}