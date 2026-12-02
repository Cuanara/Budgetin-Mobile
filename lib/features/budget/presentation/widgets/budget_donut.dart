import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import 'package:flutter/foundation.dart';

/// Warna segmen/legend berdasarkan urutan kategori.
Color budgetColorAt(int index) =>
    AppColors.chartShades[index % AppColors.chartShades.length];

class DonutSegment {
  const DonutSegment({
    required this.label,
    required this.percent,
    required this.amount,
    required this.color,
  });

  final String label;
  final int percent;

  /// Teks nominal, misal "Rp 1.200.000".
  final String amount;
  final Color color;
}

Offset _lastTap = Offset.zero;

class BudgetDonut extends StatelessWidget {
  const BudgetDonut({
    super.key,
    required this.segments,
    required this.centerLabel,
    required this.centerValue,
    this.selectedIndex,
    this.onSelect,
    this.size = 170,
    
  });

  final List<DonutSegment> segments;
  final String centerLabel;
  final String centerValue;
  final int? selectedIndex;

  /// Dipanggil dengan index segmen yang di-klik, atau null kalau klik di luar cincin.
  final ValueChanged<int?>? onSelect;
  final double size;

  double get _stroke => size * 0.17;

  /// Cari segmen dari posisi sentuh. Area dibuat longgar supaya mudah kena jari.
  /// Null kalau menyentuh lubang tengah atau jauh di luar cincin.
  int? _hitTest(Offset p) {
    final c = Offset(size / 2, size / 2);
    final dx = p.dx - c.dx;
    final dy = p.dy - c.dy;
    final dist = math.sqrt(dx * dx + dy * dy);

    final outer = size / 2;
    final inner = outer - _stroke - 20; // toleransi ke arah dalam
    if (dist < inner || dist > outer + 12) return null;

    // 0 = jam 12, searah jarum jam
    var angle = math.atan2(dy, dx) + math.pi / 2;
    if (angle < 0) angle += 2 * math.pi;
    final pct = angle / (2 * math.pi) * 100;

    var acc = 0.0;
    for (var i = 0; i < segments.length; i++) {
      acc += segments[i].percent;
      if (pct < acc) return i;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final sel = (selectedIndex != null && selectedIndex! < segments.length)
        ? segments[selectedIndex!]
        : null;

    return SizedBox(
      width: size,
      height: size,
            child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (d) => _lastTap = d.localPosition,
        onTap: () {
          final hit = _hitTest(_lastTap);
          debugPrint('🍩 donut tap: segmen = $hit');
          onSelect?.call(hit == selectedIndex ? null : hit);
        },
        child: Stack(
          alignment: Alignment.center,
          children: [
            CustomPaint(
              size: Size.square(size),
              painter: _DonutPainter(
                segments: segments,
                stroke: _stroke,
                selectedIndex: selectedIndex,
              ),
            ),
            IgnorePointer(
              child: SizedBox(
                width: size - _stroke * 2 - 16,
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 180),
                  child: sel == null
                      ? _CenterText(
                          key: const ValueKey('total'),
                          label: centerLabel,
                          value: centerValue,
                          valueSize: 20,
                        )
                      : _CenterText(
                          key: ValueKey('seg-$selectedIndex'),
                          label: sel.label,
                          value: '${sel.percent}%',
                          caption: sel.amount,
                          valueSize: 24,
                          valueColor: sel.color,
                        ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CenterText extends StatelessWidget {
  const _CenterText({
    super.key,
    required this.label,
    required this.value,
    required this.valueSize,
    this.caption,
    this.valueColor,
  });

  final String label;
  final String value;
  final String? caption;
  final double valueSize;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 10, color: AppColors.textSecondary),
        ),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: valueSize,
            fontWeight: FontWeight.w800,
            color: valueColor ?? AppColors.textPrimary,
          ),
        ),
        if (caption != null)
          Text(
            caption!,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
      ],
    );
  }
}

class _DonutPainter extends CustomPainter {
  _DonutPainter({
    required this.segments,
    required this.stroke,
    required this.selectedIndex,
  });

  final List<DonutSegment> segments;
  final double stroke;
  final int? selectedIndex;

  static const _grow = 6.0; // tambahan tebal segmen terpilih

  @override
  void paint(Canvas canvas, Size size) {
    final inset = (stroke + _grow) / 2;
    final rect = Rect.fromLTWH(
      inset,
      inset,
      size.width - inset * 2,
      size.height - inset * 2,
    );

    final paint = Paint()..style = PaintingStyle.stroke;

    // Lingkaran dasar (kalau total jatah belum 100%)
    paint
      ..strokeWidth = stroke
      ..color = AppColors.primarySoft;
    canvas.drawArc(rect, 0, 2 * math.pi, false, paint);

    const gap = 0.035;
    var start = -math.pi / 2;
    final hasSelection = selectedIndex != null;

    for (var i = 0; i < segments.length; i++) {
      final s = segments[i];
      final sweep = s.percent / 100 * 2 * math.pi;
      if (sweep > 0) {
        final selected = i == selectedIndex;
        paint
          ..strokeWidth = selected ? stroke + _grow : stroke
          ..color = hasSelection && !selected
              ? s.color.withValues(alpha: 0.4)
              : s.color;
        canvas.drawArc(
          rect,
          start + gap / 2,
          math.max(0, sweep - gap),
          false,
          paint,
        );
      }
      start += sweep;
    }
  }

  @override
  bool shouldRepaint(covariant _DonutPainter old) => true;
}
