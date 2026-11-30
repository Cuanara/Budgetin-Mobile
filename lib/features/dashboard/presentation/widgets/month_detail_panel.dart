import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/formatter.dart';
import '../../domain/entities/yearly_expense.dart';

class MonthDetailPanel extends StatelessWidget {
  const MonthDetailPanel({
    super.key,
    required this.year,
    required this.month,
    this.arrowX = 0,
  });

  final int year;
  final MonthlyExpense month;

  /// Posisi tengah panah (px dari sisi kiri popup).
  final double arrowX;

  static const double width = 260;

  @override
  Widget build(BuildContext context) {
    final categories = month.categories.where((c) => c.amount > 0).toList();
    final top = categories.take(3).toList();

    return SizedBox(
      width: width,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.12),
                  blurRadius: 16,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        '${Formatter.monthName(month.month)} $year',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                    Text(
                      Formatter.rupiah(month.total),
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: AppColors.success,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                if (categories.isEmpty)
                  const Text(
                    'Belum ada pengeluaran di bulan ini.',
                    style: TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  )
                else ...[
                  Row(
                    children: [
                      for (var i = 0; i < categories.length; i++) ...[
                        if (i > 0) const SizedBox(width: 4),
                        Expanded(
                          flex: categories[i].amount,
                          child: Container(
                            height: 6,
                            decoration: BoxDecoration(
                              color: AppColors.chartShades[
                                  i % AppColors.chartShades.length],
                              borderRadius: BorderRadius.circular(3),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 14),
                  for (var i = 0; i < top.length; i++)
                    Padding(
                      padding: EdgeInsets.only(
                        bottom: i == top.length - 1 ? 0 : 8,
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 8,
                            height: 8,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: AppColors.chartShades[
                                  i % AppColors.chartShades.length],
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              top[i].name,
                              style: const TextStyle(
                                fontSize: 14,
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ),
                          Text(
                            Formatter.rupiah(top[i].amount),
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ],
            ),
          ),
          // Panah ke bawah
          Padding(
            padding:
                EdgeInsets.only(left: (arrowX - 8).clamp(12.0, width - 28)),
            child: CustomPaint(
              size: const Size(16, 8),
              painter: _ArrowPainter(),
            ),
          ),
        ],
      ),
    );
  }
}

class _ArrowPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width, 0)
      ..lineTo(size.width / 2, size.height)
      ..close();
    canvas.drawShadow(path, Colors.black.withOpacity(0.25), 3, false);
    canvas.drawPath(path, Paint()..color = Colors.white);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}