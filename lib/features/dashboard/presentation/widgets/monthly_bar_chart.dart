import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/formatter.dart';
import '../../domain/entities/yearly_expense.dart';

class MonthlyBarChart extends StatelessWidget {
  const MonthlyBarChart({
    super.key,
    required this.months,
    required this.selectedMonth,
    required this.onMonthTap,
    this.onMonthHover,
  });

  final List<MonthlyExpense> months;
  final int? selectedMonth;
  final ValueChanged<int> onMonthTap;

  /// Dipanggil saat kursor masuk ke kolom bulan atau keluar.
  final ValueChanged<int?>? onMonthHover;

  /// Tinggi area grafik, tidak termasuk label bulan.
  static const double plotHeight = 160;
  static const double _axisWidth = 34;

  /// Jarak dari sisi kiri chart sampai awal area batang.
  static const double plotLeftOffset = _axisWidth + 8;

  static const double _barTopRadius = 8;

  static const _ticks = [100, 80, 60, 40, 20, 0];

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        SizedBox(
          height: plotHeight,
          child: Row(
            children: [
              SizedBox(
                width: _axisWidth,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    for (final tick in _ticks)
                      Text(
                        '$tick%',
                        style: const TextStyle(
                          fontSize: 9,
                          color: AppColors.textSecondary,
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          for (var i = 0; i < _ticks.length; i++)
                            const Divider(
                              height: 1,
                              thickness: 1,
                              color: AppColors.inputBorder,
                            ),
                        ],
                      ),
                    ),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (final month in months)
                          Expanded(
                            child: MouseRegion(
                              cursor: SystemMouseCursors.click,
                              onEnter: (_) =>
                                  onMonthHover?.call(month.month),
                              onExit: (_) => onMonthHover?.call(null),
                              child: GestureDetector(
                                behavior: HitTestBehavior.opaque,
                                onTap: () => onMonthTap(month.month),
                                child: Align(
                                  alignment: Alignment.bottomCenter,
                                  child: FractionallySizedBox(
                                    widthFactor: 0.6,
                                    heightFactor: math
                                            .min(
                                              100.0,
                                              math.max(0.0, month.percent),
                                            ) /
                                        100,
                                    child: AnimatedContainer(
                                      duration:
                                          const Duration(milliseconds: 200),
                                      curve: Curves.easeOutCubic,
                                      decoration: BoxDecoration(
                                        color: month.month == selectedMonth
                                            ? AppColors.chartActive
                                            : AppColors.chartInactive,
                                        borderRadius: const BorderRadius.only(
                                          topLeft: Radius.circular(
                                            _barTopRadius,
                                          ),
                                          topRight: Radius.circular(
                                            _barTopRadius,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            const SizedBox(width: plotLeftOffset),
            for (final month in months)
              Expanded(
                child: Text(
                  Formatter.monthShort(month.month),
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  style: TextStyle(
                    fontSize: 9,
                    fontWeight: month.month == selectedMonth
                        ? FontWeight.w800
                        : FontWeight.w400,
                    color: month.month == selectedMonth
                        ? AppColors.textPrimary
                        : AppColors.textSecondary,
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}