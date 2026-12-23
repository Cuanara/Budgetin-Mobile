import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/formatter.dart';
import '../../../../routes/app_routes.dart';
import '../../../../shared/navigation/bottom_nav_router.dart';
import '../../../../shared/widgets/app_bottom_nav.dart';
import '../../../../shared/widgets/app_toast.dart';
import '../../../../shared/widgets/brand_logo.dart';
import '../../../notification/presentation/widgets/notification_bell.dart';
import '../../../profile/presentation/widgets/account_menu_button.dart';
import '../../domain/entities/savings_target.dart';
import '../controllers/savings_controller.dart';
import '../widgets/add_target_dialog.dart';
import '../widgets/savings_rows.dart';

class SavingsScreen extends GetView<SavingsController> {
  const SavingsScreen({super.key});

  static const double _maxWidth = 480;

  Future<void> _openAddTarget(BuildContext context) async {
    final r = await showAddTargetDialog(
      context,
      existingNames: controller.targets.map((t) => t.name).toList(),
    );
    if (r == null) return;

    final res = await controller.addTarget(r.name, r.target);

    if (res.error != null) {
      AppToast.error(res.error!);
      return;
    }

    AppToast.success('Target "${r.name}" ditambahkan');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      bottomNavigationBar: AppBottomNav(
        currentIndex: 3,
        onTap: (i) => goToTab(i, current: 3),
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
            if (controller.isLoading.value && controller.targets.isEmpty) {
              return const Center(
                child: CircularProgressIndicator(color: AppColors.primary),
              );
            }

            if (controller.errorMessage.value != null &&
                controller.targets.isEmpty) {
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

            final goals = controller.goals;
            final shown = goals.length <= 3 ? goals : goals.take(3).toList();

            // Baris Wishlist selalu dibuat otomatis setelah target pertama
            // (atau di paling atas jika belum ada target).
            final rows = <Widget>[];
            if (shown.isEmpty) {
              rows.add(
                const _SavingsWishlistDropdown(
                  key: ValueKey('wishlist-dropdown'),
                ),
              );
            } else {
              for (var i = 0; i < shown.length; i++) {
                rows.add(SavingsGoalRow(target: shown[i], fallbackIndex: i));

                if (i == 0) {
                  rows.add(
                    const _SavingsWishlistDropdown(
                      key: ValueKey('wishlist-dropdown'),
                    ),
                  );
                }
              }
            }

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
                      const SizedBox(height: 12),
                      Align(
                        alignment: Alignment.centerRight,
                        child: ElevatedButton.icon(
                          onPressed: () => _openAddTarget(context),
                          icon: const Icon(Icons.add, size: 16),
                          label: const Text(
                            'Tambah target',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            foregroundColor: Colors.white,
                            elevation: 0,
                            shape: const StadiumBorder(),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 18,
                              vertical: 12,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      SavingsTotalCard(
                        total: controller.totalTarget,
                        activeCount: controller.notAchievedCount,
                      ),
                      const SizedBox(height: 12),
                      _AchievedSummaryCard(
                        progress: controller.overallProgress,
                        achieved: controller.achievedCount,
                        total: controller.activeCount,
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          const Expanded(
                            child: Text(
                              'Target tabungan',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w800,
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ),
                          InkWell(
                            onTap: () {
                              controller.clearQuery();
                              Get.toNamed(AppRoutes.savingsAll);
                            },
                            borderRadius: BorderRadius.circular(12),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.primarySoft,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: const Text(
                                'Lihat semua',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.primary,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Container(
                        decoration: savingsCardDecoration(),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            for (var i = 0; i < rows.length; i++) ...[
                              if (i > 0)
                                const Divider(
                                  height: 1,
                                  color: AppColors.inputBorder,
                                ),
                              rows[i],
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

class _AchievedSummaryCard extends StatelessWidget {
  const _AchievedSummaryCard({
    required this.progress,
    required this.achieved,
    required this.total,
  });

  final double progress;
  final int achieved;
  final int total;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: savingsCardDecoration(),
      child: Column(
        children: [
          SizedBox(
            width: 68,
            height: 68,
            child: Stack(
              alignment: Alignment.center,
              children: [
                SizedBox(
                  width: 68,
                  height: 68,
                  child: CircularProgressIndicator(
                    value: progress,
                    strokeWidth: 7,
                    backgroundColor: AppColors.inputBorder,
                    valueColor: const AlwaysStoppedAnimation(AppColors.success),
                  ),
                ),
                Text(
                  '${(progress * 100).floor()}%',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Text.rich(
            TextSpan(
              text: 'Tercapai ',
              style: const TextStyle(
                fontSize: 11,
                color: AppColors.textSecondary,
              ),
              children: [
                TextSpan(
                  text: '$achieved dari $total',
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Baris dropdown Wishlist yang menampilkan daftar item wishlist dari controller.
class _SavingsWishlistDropdown extends StatefulWidget {
  const _SavingsWishlistDropdown({super.key});

  @override
  State<_SavingsWishlistDropdown> createState() =>
      _SavingsWishlistDropdownState();
}

class _SavingsWishlistDropdownState extends State<_SavingsWishlistDropdown> {
  static const double _rowHeight = 72;
  bool _isExpanded = false;

  @override
  Widget build(BuildContext context) {
    final c = Get.find<SavingsController>();

    return Obx(() {
      final wishlistItems = c.wishlist;

      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InkWell(
            onTap: () => setState(() => _isExpanded = !_isExpanded),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: _rowHeight),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                child: Row(
                  children: [
                    const SavingsIconBox(Icons.favorite_border),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        wishlistItems.isEmpty
                            ? 'Wishlist'
                            : 'Wishlist (${wishlistItems.length})',
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                    Icon(
                      _isExpanded
                          ? Icons.keyboard_arrow_up_rounded
                          : Icons.keyboard_arrow_down_rounded,
                      size: 20,
                      color: AppColors.textPrimary,
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (_isExpanded) ...[
            if (wishlistItems.isEmpty)
              const Padding(
                padding: EdgeInsets.fromLTRB(14, 4, 14, 18),
                child: Text(
                  'Belum ada wishlist.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
              )
            else
              for (var i = 0; i < wishlistItems.length; i++) ...[
                const Divider(
                  height: 1,
                  indent: 14,
                  endIndent: 14,
                  color: AppColors.inputBorder,
                ),
                _WishlistSubRow(item: wishlistItems[i]),
              ],
          ],
        ],
      );
    });
  }
}

class _WishlistSubRow extends StatelessWidget {
  const _WishlistSubRow({required this.item});

  final SavingsTarget item;

  @override
  Widget build(BuildContext context) {
    final targetText = item.hasTarget
        ? ' dari ${Formatter.rupiah(item.target!, dot: true)}'
        : '';

    return Padding(
      padding: const EdgeInsets.fromLTRB(28, 10, 14, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  item.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '${item.percent}%',
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: AppColors.primary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            '${Formatter.rupiah(item.saved, dot: true)}$targetText',
            style: const TextStyle(
              fontSize: 11,
              color: AppColors.textSecondary,
            ),
          ),
          if (item.hasTarget) ...[
            const SizedBox(height: 6),
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: item.progress,
                minHeight: 6,
                backgroundColor: AppColors.primarySoft,
                valueColor: const AlwaysStoppedAnimation(AppColors.primary),
              ),
            ),
          ],
        ],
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
              Icons.account_balance_wallet_outlined,
              size: 22,
              color: AppColors.textPrimary,
            ),
            SizedBox(width: 6),
            Text(
              'Tabungan',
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