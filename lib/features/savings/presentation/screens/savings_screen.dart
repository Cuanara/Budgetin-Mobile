import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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
import '../widgets/deposit_dialog.dart';
import '../widgets/deposit_success_dialog.dart';
import '../widgets/savings_rows.dart';
import '../widgets/wishlist_list_dialog.dart';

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
    if (!context.mounted) return;
    await _openDeposit(context, targetId: res.id);
  }

  Future<void> _openDeposit(BuildContext context, {String? targetId}) async {
    if (controller.targets.isEmpty) {
      AppToast.error('Buat target dulu sebelum menyetor');
      return;
    }

    final req = await showDepositDialog(
      context,
      targets: controller.targets.toList(),
      balance: controller.balance.value,
      initialTargetId: targetId,
    );
    if (req == null) return;

    final error = await controller.deposit(req.targetId, req.amount);
    if (error != null) {
      AppToast.error(error);
      return;
    }

    final t = controller.byId(req.targetId);
    if (t == null || !context.mounted) return;
    await showDepositSuccessDialog(context, target: t, amount: req.amount);
  }

  Future<void> _openLink(SavingsTarget t) async {
    if (t.link == null) {
      AppToast.error('Wishlist ini belum punya link pembelian');
      return;
    }
    // Tanpa package tambahan: link disalin. Ganti ke url_launcher kalau mau dibuka langsung.
    await Clipboard.setData(ClipboardData(text: t.link!));
    AppToast.success('Link pembelian disalin');
  }

  void _openWishlistDialog(BuildContext context) {
    showWishlistListDialog(
      context,
      items: controller.wishlist,
      onOpenLink: _openLink,
    );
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
            final wishlist = controller.wishlist;
            final shown = goals.length <= 3 ? goals : goals.take(3).toList();

            // Baris Wishlist disisipkan setelah target pertama
            final rows = <Widget>[];
            for (var i = 0; i < shown.length; i++) {
              rows.add(
                SavingsGoalRow(target: shown[i], icon: savingsGoalIcon(i)),
              );
              if (i == 0 && wishlist.isNotEmpty) {
                rows.add(
                  SavingsWishlistRow(
                    count: wishlist.length,
                    onTap: () => _openWishlistDialog(context),
                  ),
                );
              }
            }
            if (shown.isEmpty && wishlist.isNotEmpty) {
              rows.add(
                SavingsWishlistRow(
                  count: wishlist.length,
                  onTap: () => _openWishlistDialog(context),
                ),
              );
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
                              fontSize: 12,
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
                      _TotalCard(
                        total: controller.totalSaved,
                        activeCount: controller.activeCount,
                      ),
                      const SizedBox(height: 12),
                      IntrinsicHeight(
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Expanded(
                              child: _BalanceCard(
                                balance: controller.balance.value,
                                onDeposit: () => _openDeposit(context),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: _AchievedCard(
                                progress: controller.overallProgress,
                                achieved: controller.achievedCount,
                                total: controller.activeCount,
                              ),
                            ),
                          ],
                        ),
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
                          if (goals.length > 3)
                            InkWell(
                              onTap: () {
                                // kata kunci lama tidak ikut terbawa ke halaman "Lihat semua"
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
                        decoration: _cardDecoration(),
                        child: rows.isEmpty
                            ? const Padding(
                                padding: EdgeInsets.symmetric(vertical: 32),
                                child: Center(
                                  child: Text(
                                    'Belum ada target tabungan.',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                ),
                              )
                            : Column(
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

BoxDecoration _cardDecoration() => BoxDecoration(
  color: Colors.white,
  borderRadius: BorderRadius.circular(16),
  boxShadow: const [
    BoxShadow(color: Color(0x0F000000), blurRadius: 10, offset: Offset(0, 2)),
  ],
);

class _TotalCard extends StatelessWidget {
  const _TotalCard({required this.total, required this.activeCount});

  final int total;
  final int activeCount;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: _cardDecoration(),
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

class _BalanceCard extends StatelessWidget {
  const _BalanceCard({required this.balance, required this.onDeposit});

  final int balance;
  final VoidCallback onDeposit;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: _cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Saldo tersedia',
            style: TextStyle(fontSize: 11, color: AppColors.textSecondary),
          ),
          const SizedBox(height: 14),
          Text(
            Formatter.rupiah(balance, dot: true),
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            height: 34,
            child: OutlinedButton(
              onPressed: onDeposit,
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.primary,
                side: const BorderSide(color: AppColors.inputBorder),
                shape: const StadiumBorder(),
                padding: EdgeInsets.zero,
              ),
              child: const Text(
                'Setor',
                style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AchievedCard extends StatelessWidget {
  const _AchievedCard({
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
      padding: const EdgeInsets.all(14),
      decoration: _cardDecoration(),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          SizedBox(
            width: 58,
            height: 58,
            child: Stack(
              alignment: Alignment.center,
              children: [
                SizedBox(
                  width: 58,
                  height: 58,
                  child: CircularProgressIndicator(
                    value: progress,
                    strokeWidth: 6,
                    backgroundColor: AppColors.primarySoft,
                    valueColor: const AlwaysStoppedAnimation(AppColors.success),
                  ),
                ),
                Text(
                  '${(progress * 100).floor()}%',
                  style: const TextStyle(
                    fontSize: 12,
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