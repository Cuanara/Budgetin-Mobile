import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/formatter.dart';
import '../../../../core/utils/money_utils.dart';
import '../../../../shared/navigation/bottom_nav_router.dart';
import '../../../../shared/widgets/app_bottom_nav.dart';
import '../../../../shared/widgets/app_toast.dart';
import '../../../../shared/widgets/brand_logo.dart';
import '../../../notification/presentation/widgets/notification_bell.dart';
import '../../../profile/presentation/widgets/account_menu_button.dart';
import '../../domain/entities/budget_category.dart';
import '../controllers/budget_controller.dart';
import '../widgets/add_category_dialog.dart';
import '../widgets/budget_category_card.dart';
import '../widgets/budget_donut.dart';
import '../widgets/confirm_delete_dialog.dart';

class BudgetScreen extends GetView<BudgetController> {
  const BudgetScreen({super.key});

  static const double _maxWidth = 480;

  Future<void> _saveIncome(int value) async {
    if (value == controller.income.value) return;
    final error = await controller.setIncome(value);
    if (error != null) {
      AppToast.error(error);
    } else {
      AppToast.success('Pemasukan diperbarui');
    }
  }

  Future<void> _openAdd(BuildContext context) async {
    final input = await showAddCategoryDialog(
      context,
      income: controller.income.value,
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

  Future<void> _confirmDelete(BuildContext context, BudgetCategory c) async {
    final ok = await showConfirmDeleteDialog(context, name: c.name);
    if (ok != true) return;

    final error = await controller.removeCategory(c.id);
    if (error != null) {
      AppToast.error(error);
    } else {
      AppToast.success('Kategori "${c.name}" dihapus');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      bottomNavigationBar: AppBottomNav(
        currentIndex: 2,
        onTap: (i) => goToTab(i, current: 2),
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

            final income = controller.income.value;
            final cats = controller.categories.toList();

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
                      const SizedBox(height: 16),
                      _IncomeCard(
                        income: income,
                        onSave: _saveIncome,
                        onAdd: () => _openAdd(context),
                      ),
                      const SizedBox(height: 12),
                      _AllocationCard(income: income, categories: cats),
                      const SizedBox(height: 12),
                      if (cats.isEmpty)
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
                        for (final c in cats)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: BudgetCategoryCard(
                              category: c,
                              allocation: controller.allocationOf(c),
                              onDelete: () => _confirmDelete(context, c),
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
            Icon(Icons.pie_chart_outline, size: 22, color: AppColors.textPrimary),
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

/// Kartu pemasukan utama. Nilai disimpan saat selesai mengetik / kehilangan fokus.
class _IncomeCard extends StatefulWidget {
  const _IncomeCard({
    required this.income,
    required this.onSave,
    required this.onAdd,
  });

  final int income;
  final ValueChanged<int> onSave;
  final VoidCallback onAdd;

  @override
  State<_IncomeCard> createState() => _IncomeCardState();
}

class _IncomeCardState extends State<_IncomeCard> {
  late final _c = TextEditingController(text: groupThousands(widget.income));
  final _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    _focus.addListener(() {
      if (!_focus.hasFocus) _commit();
    });
  }

  @override
  void didUpdateWidget(covariant _IncomeCard old) {
    super.didUpdateWidget(old);
    if (old.income != widget.income && !_focus.hasFocus) {
      _c.text = groupThousands(widget.income);
    }
  }

  @override
  void dispose() {
    _c.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _commit() {
    final v = int.tryParse(_c.text.replaceAll('.', '')) ?? 0;
    if (v <= 0) {
      _c.text = groupThousands(widget.income); // kembalikan nilai lama
      return;
    }
    widget.onSave(v);
  }

  @override
  Widget build(BuildContext context) {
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
          const Text(
            'Pemasukan utama bulan ini',
            style: TextStyle(fontSize: 11, color: AppColors.textSecondary),
          ),
          const SizedBox(height: 6),
          TextField(
            controller: _c,
            focusNode: _focus,
            keyboardType: TextInputType.number,
            inputFormatters: [ThousandsInputFormatter()],
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => _focus.unfocus(),
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
            decoration: InputDecoration(
              prefixText: 'Rp ',
              prefixStyle: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
              isDense: true,
              filled: true,
              fillColor: Colors.white,
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(color: AppColors.success),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
              ),
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 42,
            child: OutlinedButton(
              onPressed: widget.onAdd,
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.textPrimary,
                side: const BorderSide(color: AppColors.inputBorder),
                shape: const StadiumBorder(),
              ),
              child: const Text(
                '+ Tambah kategori',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
              ),
            ),
          ),
        ],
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

  void _select(int? i) => setState(() => _selected = i);

  @override
  void didUpdateWidget(covariant _AllocationCard old) {
    super.didUpdateWidget(old);
    // Kategori berubah (tambah/hapus): reset pilihan supaya tidak salah segmen
    if (old.categories.length != widget.categories.length) _selected = null;
  }

  @override
  Widget build(BuildContext context) {
    final cats = widget.categories;
    final total = cats.fold<int>(0, (s, c) => s + c.percent);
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
                for (var i = 0; i < cats.length; i++)
                  DonutSegment(
                    label: cats[i].name,
                    percent: cats[i].percent,
                    amount: Formatter.rupiah(
                      widget.income * cats[i].percent ~/ 100,
                      dot: true,
                    ),
                    color: budgetColorAt(i),
                  ),
              ],
              centerLabel: 'Pemasukan',
              centerValue: compactRupiah(widget.income),
              selectedIndex: _selected,
              onSelect: _select,
            ),
          ),
          const SizedBox(height: 16),
          for (var i = 0; i < cats.length; i++)
            _LegendRow(
              color: budgetColorAt(i),
              name: cats[i].name,
              percent: cats[i].percent,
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
                  decoration: BoxDecoration(color: color, shape: BoxShape.circle),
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