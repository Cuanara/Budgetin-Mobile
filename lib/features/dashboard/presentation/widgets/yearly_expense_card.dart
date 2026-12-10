import 'dart:math' as math;

import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/formatter.dart';
import '../../domain/entities/yearly_expense.dart';
import 'dashboard_card.dart';
import 'month_detail_panel.dart';
import 'monthly_bar_chart.dart';

class YearlyExpenseCard extends StatefulWidget {
  const YearlyExpenseCard({
    super.key,
    required this.data,
    required this.isLoading,
    required this.errorMessage,
    required this.years,
    required this.selectedYear,
    required this.selectedMonth,
    required this.onYearChanged,
    required this.onMonthTap,
    required this.onRetry,
  });

  final YearlyExpense? data;
  final bool isLoading;
  final String? errorMessage;
  final List<int> years;
  final int selectedYear;
  final int? selectedMonth;
  final ValueChanged<int> onYearChanged;
  final ValueChanged<int> onMonthTap;
  final VoidCallback onRetry;

  @override
  State<YearlyExpenseCard> createState() => _YearlyExpenseCardState();
}

class _YearlyExpenseCardState extends State<YearlyExpenseCard> {
  int? _hoveredMonth;

  void _handleHover(int? month) {
    if (month != null) {
      if (_hoveredMonth != month) setState(() => _hoveredMonth = month);
    } else if (_hoveredMonth != null) {
      setState(() => _hoveredMonth = null);
    }
  }

  MonthlyExpense? _findMonth(YearlyExpense d) {
    // hover diprioritaskan; kalau tidak ada hover, pakai bulan yang di-tap
    final month = _hoveredMonth ?? widget.selectedMonth;
    if (month == null) return null;
    for (final m in d.months) {
      if (m.month == month) return m;
    }
    return null;
  }

  /// Daftar tahun untuk dropdown (dari controller), urut dari terbaru,
  /// dan selalu memuat tahun yang sedang dipilih.
  List<int> get _yearOptions {
    final set = <int>{...widget.years, widget.selectedYear};
    return set.toList()..sort((a, b) => b.compareTo(a));
  }

  @override
  Widget build(BuildContext context) {
    final d = widget.data;

    if (d == null) {
      // Pilihan tahun tetap tampil saat loading / error, supaya user bisa
      // pindah ke tahun lain (mis. kembali dari tahun yang belum ada datanya).
      return DashboardCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Pengeluaran Tahunan',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerRight,
              child: _YearPicker(
                years: _yearOptions,
                selected: widget.selectedYear,
                onChanged: widget.onYearChanged,
              ),
            ),
            SizedBox(
              height: 220,
              child: Center(
                child: widget.isLoading
                    ? const CircularProgressIndicator(color: AppColors.primary)
                    : Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            widget.errorMessage ?? 'Gagal memuat data.',
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: AppColors.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 8),
                          TextButton(
                            onPressed: widget.onRetry,
                            style: TextButton.styleFrom(
                              foregroundColor: AppColors.primary,
                            ),
                            child: const Text('Coba lagi'),
                          ),
                        ],
                      ),
              ),
            ),
          ],
        ),
      );
    }

    final month = _findMonth(d);

    return DashboardCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Pengeluaran Tahunan',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.primarySoft,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  '${Formatter.percent(d.budgetUsedPercent)} dari budget tahunan',
                  style: const TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerRight,
            child: _YearPicker(
              years: _yearOptions,
              selected: widget.selectedYear,
              onChanged: widget.onYearChanged,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            Formatter.rupiah(d.total),
            style: const TextStyle(
              fontSize: 30,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 16),
          LayoutBuilder(
            builder: (context, constraints) {
              const leftOffset = MonthlyBarChart.plotLeftOffset;
              final slot = (constraints.maxWidth - leftOffset) / 12;

              double barCenterX = 0;
              double popupLeft = 0;
              double barTopY = 0;

              if (month != null) {
                barCenterX = leftOffset + (month.month - 0.5) * slot;
                popupLeft = (barCenterX - MonthDetailPanel.width / 2).clamp(
                  0.0,
                  math.max(0.0, constraints.maxWidth - MonthDetailPanel.width),
                );
                final pct = math.min(100.0, math.max(0.0, month.percent));
                barTopY = MonthlyBarChart.plotHeight * (1 - pct / 100);
              }

              return Stack(
                clipBehavior: Clip.none,
                children: [
                  MonthlyBarChart(
                    months: d.months,
                    selectedMonth: widget.selectedMonth,
                    onMonthTap: widget.onMonthTap,
                    onMonthHover: _handleHover,
                  ),
                  if (month != null)
                    Positioned(
                      left: popupLeft,
                      top: barTopY - 4,
                      // IgnorePointer: kursor tembus ke chart di bawahnya,
                      // jadi popup tidak berkedip saat kursor lewat di atasnya
                      child: IgnorePointer(
                        child: FractionalTranslation(
                          translation: const Offset(0, -1),
                          child: TweenAnimationBuilder<double>(
                            key: ValueKey(month.month),
                            tween: Tween(begin: 0.0, end: 1.0),
                            duration: const Duration(milliseconds: 180),
                            curve: Curves.easeOutCubic,
                            builder: (context, t, child) {
                              final arrowAlignX =
                                  (((barCenterX - popupLeft) /
                                                  MonthDetailPanel.width) *
                                              2 -
                                          1)
                                      .clamp(-1.0, 1.0);
                              return Opacity(
                                opacity: t,
                                child: Transform.scale(
                                  scale: 0.85 + 0.15 * t,
                                  alignment: Alignment(arrowAlignX, 1),
                                  child: child,
                                ),
                              );
                            },
                            child: MonthDetailPanel(
                              year: d.year,
                              month: month,
                              arrowX: barCenterX - popupLeft,
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

/// Dropdown tahun: menu overlay (melayang), teks rata kiri,
/// tahun terpilih berlatar hijau.
class _YearPicker extends StatefulWidget {
  const _YearPicker({
    required this.years,
    required this.selected,
    required this.onChanged,
  });

  final List<int> years;
  final int selected;
  final ValueChanged<int> onChanged;

  @override
  State<_YearPicker> createState() => _YearPickerState();
}

class _YearPickerState extends State<_YearPicker> {
  final _portal = OverlayPortalController();
  final _link = LayerLink();
  bool _open = false;

  void _toggle() {
    if (_portal.isShowing) {
      _portal.hide();
    } else {
      _portal.show();
    }
    setState(() => _open = _portal.isShowing);
  }

  void _close() {
    if (_portal.isShowing) _portal.hide();
    if (mounted) setState(() => _open = false);
  }

  @override
  Widget build(BuildContext context) {
    return CompositedTransformTarget(
      link: _link,
      child: OverlayPortal(
        controller: _portal,
        overlayChildBuilder: (_) => _buildMenu(),
        child: Material(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          child: InkWell(
            onTap: _toggle,
            borderRadius: BorderRadius.circular(20),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: _open ? AppColors.primary : AppColors.inputBorder,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.calendar_today_outlined,
                    size: 14,
                    color: AppColors.textPrimary,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '${widget.selected}',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Icon(
                    _open
                        ? Icons.keyboard_arrow_up
                        : Icons.keyboard_arrow_down,
                    size: 18,
                    color: AppColors.textPrimary,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildMenu() {
    return Stack(
      children: [
        // Tap di luar menu = tutup.
        Positioned.fill(
          child: GestureDetector(
            behavior: HitTestBehavior.translucent,
            onTap: _close,
          ),
        ),
        CompositedTransformFollower(
          link: _link,
          targetAnchor: Alignment.bottomRight,
          followerAnchor: Alignment.topRight,
          offset: const Offset(0, 6),
          showWhenUnlinked: false,
          child: Align(
            alignment: Alignment.topRight,
            child: Material(
              color: Colors.white,
              elevation: 8,
              shadowColor: const Color(0x33000000),
              borderRadius: BorderRadius.circular(14),
              child: Container(
                width: 120,
                constraints: const BoxConstraints(maxHeight: 220),
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.inputBorder),
                ),
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (final year in widget.years)
                        _YearOption(
                          label: '$year',
                          selected: year == widget.selected,
                          onTap: () {
                            // Tutup dulu sebelum parent rebuild.
                            _close();
                            widget.onChanged(year);
                          },
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _YearOption extends StatelessWidget {
  const _YearOption({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AppColors.unreadBg : Colors.transparent,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          width: double.infinity,
          alignment: Alignment.centerLeft,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: selected ? FontWeight.w800 : FontWeight.w500,
              color: AppColors.textPrimary,
            ),
          ),
        ),
      ),
    );
  }
}