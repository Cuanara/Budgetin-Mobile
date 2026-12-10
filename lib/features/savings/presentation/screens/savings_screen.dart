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
import '../widgets/savings_wishlist_item_card.dart';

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

  Future<void> _openLink(SavingsTarget target) async {
    if (target.link == null) {
      AppToast.error('Wishlist ini belum punya link pembelian');
      return;
    }

    // Link disalin ke clipboard. Bisa diganti ke url_launcher jika ingin
    // membuka link langsung.
    await Clipboard.setData(ClipboardData(text: target.link!));
    AppToast.success('Link pembelian disalin');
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

            // Baris Wishlist disisipkan setelah target pertama.
            final rows = <Widget>[];

            for (var i = 0; i < shown.length; i++) {
              rows.add(
                SavingsGoalRow(target: shown[i], icon: savingsGoalIcon(i)),
              );

              if (i == 0 && wishlist.isNotEmpty) {
                rows.add(
                  _SavingsWishlistDropdown(
                    key: const ValueKey('wishlist-dropdown'),
                    items: wishlist.toList(),
                    onOpenLink: _openLink,
                  ),
                );
              }
            }

            if (shown.isEmpty && wishlist.isNotEmpty) {
              rows.add(
                _SavingsWishlistDropdown(
                  key: const ValueKey('wishlist-dropdown'),
                  items: wishlist.toList(),
                  onOpenLink: _openLink,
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
                                // Kata kunci lama tidak ikut terbawa ke
                                // halaman "Lihat semua".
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

/// Dropdown wishlist yang ditampilkan langsung di dalam daftar Tabungan.
/// Ukuran baris disamakan dengan halaman "Target Tabungan" (lihat semua).
class _SavingsWishlistDropdown extends StatefulWidget {
  const _SavingsWishlistDropdown({
    super.key,
    required this.items,
    required this.onOpenLink,
  });

  final List<SavingsTarget> items;
  final ValueChanged<SavingsTarget> onOpenLink;

  @override
  State<_SavingsWishlistDropdown> createState() =>
      _SavingsWishlistDropdownState();
}

class _SavingsWishlistDropdownState extends State<_SavingsWishlistDropdown> {
  // Tinggi baris, disamakan dengan baris target (sesuaikan kalau perlu).
  static const double _rowHeight = 72;

  // Tertutup saat pertama kali ditampilkan.
  bool _isExpanded = false;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: Column(
        mainAxisSize: MainAxisSize.min,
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
                    Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        color: AppColors.primarySoft,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(
                        Icons.favorite_border,
                        size: 18,
                        color: AppColors.primary,
                      ),
                    ),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Text(
                        'Wishlist',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                    Text(
                      '${widget.items.length}',
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(width: 6),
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
          AnimatedSize(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeInOut,
            alignment: Alignment.topCenter,
            child: _isExpanded
                ? Padding(
                    padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (var i = 0; i < widget.items.length; i++)
                          Padding(
                            padding: EdgeInsets.only(
                              bottom: i == widget.items.length - 1 ? 0 : 8,
                            ),
                            child: SizedBox(
                              width: double.infinity,
                              child: SavingsWishlistItemCard(
                                item: widget.items[i],
                                onOpenLink: () =>
                                    widget.onOpenLink(widget.items[i]),
                              ),
                            ),
                          ),
                      ],
                    ),
                  )
                : const SizedBox.shrink(),
          ),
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

BoxDecoration _cardDecoration() {
  return BoxDecoration(
    color: Colors.white,
    borderRadius: BorderRadius.circular(16),
    boxShadow: const [
      BoxShadow(color: Color(0x0F000000), blurRadius: 10, offset: Offset(0, 2)),
    ],
  );
}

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