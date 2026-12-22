import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/formatter.dart';
import '../../../../core/utils/money_utils.dart';
import '../../../../routes/app_routes.dart';
import '../../../../shared/navigation/bottom_nav_router.dart';
import '../../../../shared/widgets/app_bottom_nav.dart';
import '../../../../shared/widgets/app_toast.dart';
import '../../../../shared/widgets/brand_logo.dart';
import '../../../notification/presentation/widgets/notification_bell.dart';
import '../../../profile/presentation/widgets/account_menu_button.dart';
import '../../../savings/presentation/controllers/savings_controller.dart';
import '../../domain/entities/budget_category.dart';
import '../controllers/budget_controller.dart';
import '../controllers/budget_rollover_controller.dart';
import '../widgets/add_category_dialog.dart';
import '../widgets/budget_category_card.dart';
import '../widgets/budget_donut.dart';
import '../widgets/confirm_delete_dialog.dart';
import '../widgets/rollover_dialog.dart';

class BudgetScreen extends StatefulWidget {
  const BudgetScreen({super.key});

  @override
  State<BudgetScreen> createState() => _BudgetScreenState();
}

class _BudgetScreenState extends State<BudgetScreen> {
  static const double _maxWidth = 480;

  final controller = Get.find<BudgetController>();

  @override
  void initState() {
    super.initState();

    // Dibuka dari notifikasi "sisa budget": langsung tampilkan dialog.
    final args = Get.arguments;
    if (args is Map && args['popup'] == 'rollover') {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _openRollover();
      });
    }
  }

  Future<void> _openAdd(BuildContext context) async {
    final input = await showAddCategoryDialog(
      context,
      income: controller.budgetAmount,
      categories: controller.categories.toList(),
    );

    if (input == null) return;

    final error = await controller.addCategory(input);

    if (error != null) {
      AppToast.error(error);
    } else {
      AppToast.success('Kategori "${input.name}" ditambahkan');
    }
  }

  Future<void> _confirmDelete(
    BuildContext context,
    BudgetCategory category,
  ) async {
    final ok = await showConfirmDeleteDialog(context, name: category.name);

    if (ok != true) return;

    final error = await controller.removeCategory(category.id);

    if (error != null) {
      AppToast.error(error);
    } else {
      AppToast.success('Kategori "${category.name}" dihapus');
    }
  }

  /// Cek sisa budget bulan lalu, lalu tampilkan dialog alokasi.
  Future<void> _openRollover() async {
    final rollover = Get.find<BudgetRolloverController>();

    final result = await rollover.check();
    final check = result.check;

    if (check == null) {
      AppToast.error(
        result.error ?? 'Tidak ada sisa budget untuk dialokasikan.',
      );
      return;
    }

    // Daftar tujuan tabungan diambil dari target tabungan yang sudah ada.
    final savings = Get.isRegistered<SavingsController>()
        ? Get.find<SavingsController>()
        : null;

    if (savings != null && savings.targets.isEmpty) {
      await savings.load(silent: true);
    }

    if (!mounted) return;

    final request = await showRolloverDialog(
      context,
      check: check,
      targets: savings?.targets.toList() ?? const [],
    );

    if (request == null) return;

    final error = await rollover.submit(request);

    if (error != null) {
      AppToast.error(error);
    } else {
      AppToast.success('Sisa budget dialokasikan ke ${request.label}');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      bottomNavigationBar: AppBottomNav(
        currentIndex: 2,
        onTap: (index) => goToTab(index, current: 2),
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
            if (controller.isLoading.value && controller.categories.isEmpty) {
              return const Center(
                child: CircularProgressIndicator(color: AppColors.primary),
              );
            }

            if (controller.errorMessage.value != null &&
                controller.categories.isEmpty) {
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

            final income = controller.budgetAmount;
            final walletBalance = controller.budgetWalletBalance.value;
            final categories = controller.categories.toList();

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
                      const SizedBox(height: 8),

                      // Tombol tambah kategori terpisah dari kartu pemasukan.
                      _AddCategoryButton(onTap: () => _openAdd(context)),
                      const SizedBox(height: 8),

                      // Pemasukan hanya dibaca. Riwayat ada di dalam kartu.
                      _IncomeCard(
                        income: income,
                        onHistory: () {
                          Get.toNamed(AppRoutes.budgetHistory);
                        },
                      ),
                      const SizedBox(height: 12),

                      _AllocationCard(income: income, categories: categories),
                      const SizedBox(height: 12),

                      if (categories.isEmpty)
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 32),
                          child: Text(
                            'Belum ada kategori budget.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 13,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        )
                      else
                        for (final category in categories)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: BudgetCategoryCard(
                              category: category,
                              allocation: controller.allocationOf(category),
                              onDelete: () => _confirmDelete(context, category),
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
              Icons.pie_chart_outline,
              size: 22,
              color: AppColors.textPrimary,
            ),
            SizedBox(width: 6),
            Text(
              'Budget',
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

/// Tombol tambah kategori yang berada di bawah judul Budget.
class _AddCategoryButton extends StatelessWidget {
  const _AddCategoryButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerRight,
      child: ElevatedButton.icon(
        onPressed: onTap,
        icon: const Icon(Icons.add, size: 16),
        label: const Text(
          'Tambah kategori',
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
    );
  }
}

/// Kartu pemasukan. Nilai hanya ditampilkan dan tidak bisa diedit.
class _IncomeCard extends StatelessWidget {
  const _IncomeCard({required this.income, required this.onHistory});

  /// Diisi dengan saldo wallet Budget Bulanan.
  final int income;
  final VoidCallback onHistory;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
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
          const Text(
            'Pemasukan bulan ini',
            style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
          ),
          const SizedBox(height: 6),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppColors.success),
            ),
            child: Row(
              children: [
                const Text(
                  'Rp ',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                Expanded(
                  child: Text(
                    groupThousands(income),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          _HistoryButton(onTap: onHistory),
        ],
      ),
    );
  }
}

/// Tombol menuju halaman Riwayat Alokasi Budget.
class _HistoryButton extends StatelessWidget {
  const _HistoryButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 38,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(50),
        boxShadow: const [
          BoxShadow(
            color: Color(0x1A000000),
            blurRadius: 14,
            spreadRadius: 0,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: ElevatedButton(
        onPressed: onTap,
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.white,
          foregroundColor: AppColors.primary,
          surfaceTintColor: Colors.transparent,
          shadowColor: Colors.transparent,
          elevation: 0,
          shape: const StadiumBorder(),
        ),
        child: const Text(
          'Riwayat Alokasi Budget',
          style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
        ),
      ),
    );
  }
}

class _AllocationCard extends StatefulWidget {
  const _AllocationCard({required this.income, required this.categories});

  final int income;
  final List<BudgetCategory> categories;

  @override
  State<_AllocationCard> createState() => _AllocationCardState();
}

class _AllocationCardState extends State<_AllocationCard> {
  int? _selected;

  void _select(int? index) {
    setState(() => _selected = index);
  }

  @override
  void didUpdateWidget(covariant _AllocationCard oldWidget) {
    super.didUpdateWidget(oldWidget);

    // Kategori berubah: reset pilihan supaya tidak salah segmen.
    if (oldWidget.categories.length != widget.categories.length) {
      _selected = null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final categories = widget.categories;
    final total = categories.fold<int>(
      0,
      (sum, category) => sum + category.percent,
    );
    final free = 100 - total;

    return Container(
      padding: const EdgeInsets.all(16),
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
          const Text(
            'Alokasi budget',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 14),
          Center(
            child: BudgetDonut(
              segments: [
                for (var i = 0; i < categories.length; i++)
                  DonutSegment(
                    label: categories[i].name,
                    percent: categories[i].percent,
                    amount: Formatter.rupiah(
                      widget.income * categories[i].percent ~/ 100,
                      dot: true,
                    ),
                    color: budgetColorAt(i),
                  ),
              ],
              centerLabel: 'Pemasukan',
              centerValue: formatBudgetDonutValue(widget.income),
              selectedIndex: _selected,
              onSelect: _select,
            ),
          ),
          const SizedBox(height: 16),
          for (var i = 0; i < categories.length; i++)
            _LegendRow(
              color: budgetColorAt(i),
              name: categories[i].name,
              percent: categories[i].percent,
              selected: _selected == i,
              dimmed: _selected != null && _selected != i,
              onTap: () => _select(_selected == i ? null : i),
            ),
          if (free > 0)
            _LegendRow(
              color: AppColors.primarySoft,
              name: 'Belum dialokasikan',
              percent: free,
              dimmed: _selected != null,
            ),
        ],
      ),
    );
  }
}

class _LegendRow extends StatelessWidget {
  const _LegendRow({
    required this.color,
    required this.name,
    required this.percent,
    this.selected = false,
    this.dimmed = false,
    this.onTap,
  });

  final Color color;
  final String name;
  final int percent;
  final bool selected;
  final bool dimmed;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: dimmed ? 0.45 : 1,
      child: Material(
        color: selected ? AppColors.unreadBg : Colors.transparent,
        borderRadius: BorderRadius.circular(8),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(8),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
            child: Row(
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: color,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    name,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: selected ? FontWeight.w800 : FontWeight.w400,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
                Text(
                  '$percent%',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}