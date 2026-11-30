import 'dart:math' as math;

import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../domain/entities/dashboard_summary.dart';

class ExpenseBarChart extends StatelessWidget {
  const ExpenseBarChart({super.key, required this.items});

  final List<CategoryExpense> items;

  static const double _height = 120;
  static const double _axisWidth = 34;
  static const _ticks = [100, 80, 60, 40, 20, 0];

  @override
  Widget build(BuildContext context) {
    final maxValue = items.isEmpty
        ? 0.0
        : items.map((e) => e.percent).reduce((a, b) => math.max(a, b));

    return Column(
      children: [
        SizedBox(
          height: _height,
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
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        for (final item in items)
                          Expanded(
                            child: Align(
                              alignment: Alignment.bottomCenter,
                              child: Container(
                                width: 28,
                                height: _height *
                                    math.min(100.0, math.max(0.0, item.percent)) /
                                    100,
                                decoration: BoxDecoration(
                                  color: item.percent == maxValue
                                      ? AppColors.chartActive
                                      : AppColors.chartInactive,
                                  borderRadius: const BorderRadius.vertical(
                                    top: Radius.circular(6),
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
            const SizedBox(width: _axisWidth + 8),
            for (final item in items)
              Expanded(
                child: Text(
                  item.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 9,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}