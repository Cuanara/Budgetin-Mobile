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

  /// Dipanggil saat kursor masuk ke kolom bulan (month) atau keluar (null).
  final ValueChanged<int?>? onMonthHover;

  /// Tinggi area plot (tanpa label bulan).
  static const double plotHeight = 160;
  static const double _axisWidth = 34;

  /// Jarak dari sisi kiri chart sampai awal area bar (label Y + gap).
  static const double plotLeftOffset = _axisWidth + 8;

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
                    for (final t in _ticks)
                      Text(
                        '$t%',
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
                        for (final m in months)
                          Expanded(
                            child: MouseRegion(
                              cursor: SystemMouseCursors.click,
                              onEnter: (_) => onMonthHover?.call(m.month),
                              onExit: (_) => onMonthHover?.call(null),
                              child: GestureDetector(
                                behavior: HitTestBehavior.opaque,
                                onTap: () => onMonthTap(m.month),
                                child: Align(
                                  alignment: Alignment.bottomCenter,
                                  child: FractionallySizedBox(
                                    widthFactor: 0.6,
                                    heightFactor:
                                        math.min(
                                          100.0,
                                          math.max(0.0, m.percent),
                                        ) /
                                        100,
                                    child: AnimatedContainer(
                                      duration: const Duration(
                                        milliseconds: 200,
                                      ),
                                      decoration: BoxDecoration(
                                        color: m.month == selectedMonth
                                            ? AppColors.chartActive
                                            : AppColors.chartInactive,
                                        borderRadius:
                                            const BorderRadius.vertical(
                                              top: Radius.circular(4),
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
            for (final m in months)
              Expanded(
                child: Text(
                  Formatter.monthShort(m.month),
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  style: TextStyle(
                    fontSize: 9,
                    fontWeight: m.month == selectedMonth
                        ? FontWeight.w800
                        : FontWeight.w400,
                    color: m.month == selectedMonth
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
