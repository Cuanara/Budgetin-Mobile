import 'package:budgetin_mobile/features/profile/presentation/widgets/account_menu_button.dart';
import 'package:budgetin_mobile/shared/widgets/app_page_header.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/formatter.dart';
import '../../../../shared/navigation/bottom_nav_router.dart';
import '../../../../shared/widgets/app_bottom_nav.dart';
import '../../../../shared/widgets/search_sort_bar.dart';
import '../../../notification/presentation/widgets/notification_bell.dart';
import '../../domain/entities/savings_target.dart';
import '../controllers/savings_controller.dart';
import '../widgets/savings_rows.dart';

enum _Filter { all, active, done }

class SavingsAllScreen extends StatefulWidget {
  const SavingsAllScreen({super.key});

  @override
  State<SavingsAllScreen> createState() => _SavingsAllScreenState();
}

class _SavingsAllScreenState extends State<SavingsAllScreen> {
  static const double _maxWidth = 480;

  final c = Get.find<SavingsController>();

  _Filter _filter = _Filter.all;
  String _query = '';

  bool _matchFilter(SavingsTarget t) {
    switch (_filter) {
      case _Filter.all:
        return true;
      case _Filter.active:
        return !t.isFunded;
      case _Filter.done:
        return t.isFunded;
    }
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
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: _maxWidth),
              child: Obx(() {
                final goals = c.goals;
                final q = _query.trim().toLowerCase();

                final allCount = goals.length + 1;
                final activeCount = goals.where((t) => !t.isFunded).length;
                final doneCount = goals.where((t) => t.isFunded).length;

                final shown = goals
                    .where(_matchFilter)
                    .where((t) => q.isEmpty || t.name.toLowerCase().contains(q))
                    .toList();

                final showWishlist =
                    _filter == _Filter.all &&
                    (q.isEmpty || 'wishlist'.contains(q));

                final rows = <Widget>[];
                if (shown.isEmpty && showWishlist) {
                  rows.add(
                    const _WishlistDropdown(key: ValueKey('wishlist-dropdown')),
                  );
                } else {
                  for (var i = 0; i < shown.length; i++) {
                    rows.add(
                      SavingsGoalRow(target: shown[i], fallbackIndex: i),
                    );
                    if (i == 0 && showWishlist) {
                      rows.add(
                        const _WishlistDropdown(
                          key: ValueKey('wishlist-dropdown'),
                        ),
                      );
                    }
                  }
                }

                return RefreshIndicator(
                  color: AppColors.primary,
                  onRefresh: c.load,
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                    children: [
                      Text(
                        Formatter.longDate(DateTime.now()),
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 8),
                      AppPageHeader(
                        date: Formatter.longDate(DateTime.now()),
                        title: 'Target Tabungan',
                        titleIcon: Icons.account_balance_wallet_outlined,
                        actions: const [
                          NotificationBell(size: 40),
                          AccountMenuButton(size: 40),
                        ],
                        showBackButton: true,
                      ),
                      const SizedBox(height: 14),
                      SavingsTotalCard(
                        total: c.totalTarget,
                        activeCount: c.notAchievedCount,
                      ),
                      const SizedBox(height: 14),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: FractionallySizedBox(
                          widthFactor: 0.78,
                          child: SearchSortBar(
                            hintText: 'Cari target...',
                            onSearch: (v) => setState(() => _query = v),
                            height: 40,
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: [
                            _Chip(
                              label: 'Semua ($allCount)',
                              selected: _filter == _Filter.all,
                              onTap: () =>
                                  setState(() => _filter = _Filter.all),
                            ),
                            const SizedBox(width: 8),
                            _Chip(
                              label: 'Aktif ($activeCount)',
                              selected: _filter == _Filter.active,
                              onTap: () =>
                                  setState(() => _filter = _Filter.active),
                            ),
                            const SizedBox(width: 8),
                            _Chip(
                              label: 'Tercapai ($doneCount)',
                              selected: _filter == _Filter.done,
                              onTap: () =>
                                  setState(() => _filter = _Filter.done),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                      Container(
                        decoration: savingsCardDecoration(),
                        child: rows.isEmpty
                            ? const Padding(
                                padding: EdgeInsets.symmetric(vertical: 32),
                                child: Center(
                                  child: Text(
                                    'Target tidak ditemukan.',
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
                );
              }),
            ),
          ),
        ),
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        alignment: Alignment.center,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? AppColors.primary : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected ? AppColors.primary : AppColors.inputBorder,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: selected ? Colors.white : AppColors.textPrimary,
          ),
        ),
      ),
    );
  }
}

/// Baris dropdown Wishlist yang menampilkan daftar item wishlist dari controller.
class _WishlistDropdown extends StatefulWidget {
  const _WishlistDropdown({super.key});

  @override
  State<_WishlistDropdown> createState() => _WishlistDropdownState();
}

class _WishlistDropdownState extends State<_WishlistDropdown> {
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
            child: Padding(
              padding: const EdgeInsets.all(14),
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
              for (final item in wishlistItems) ...[
                const Divider(
                  height: 1,
                  indent: 14,
                  endIndent: 14,
                  color: AppColors.inputBorder,
                ),
                Padding(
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
                        item.hasTarget
                            ? '${Formatter.rupiah(item.saved, dot: true)} dari ${Formatter.rupiah(item.target!, dot: true)}'
                            : Formatter.rupiah(item.saved, dot: true),
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
          ],
        ],
      );
    });
  }
}