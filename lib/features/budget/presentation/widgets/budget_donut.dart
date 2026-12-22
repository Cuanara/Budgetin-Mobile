import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';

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

  /// Teks nominal, misalnya "Rp 1.200.000".
  final String amount;
  final Color color;
}

String formatBudgetDonutValue(int amount) {
  if (amount >= 1000000) {
    return 'Rp ${_compactDonutNumber(amount / 1000000)} jt';
  }

  if (amount >= 1000) {
    return 'Rp ${_compactDonutNumber(amount / 1000)} rb';
  }

  return 'Rp $amount';
}

String _compactDonutNumber(double value) {
  final fixed = value.toStringAsFixed(2);
  final trimmed = fixed.replaceFirst(RegExp(r'\.?0+$'), '');
  return trimmed.replaceAll('.', ',');
}

class _TooltipPlacement {
  const _TooltipPlacement({
    required this.left,
    required this.top,
    required this.width,
    required this.height,
    required this.arrowX,
    required this.arrowOnTop,
  });

  final double left;
  final double top;
  final double width;
  final double height;
  final double arrowX;
  final bool arrowOnTop;
}

class BudgetDonut extends StatefulWidget {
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

  /// Dipanggil dengan index segmen yang diketuk, atau null saat ditutup.
  final ValueChanged<int?>? onSelect;

  final double size;

  @override
  State<BudgetDonut> createState() => _BudgetDonutState();
}

class _BudgetDonutState extends State<BudgetDonut> {
  OverlayEntry? _tooltipEntry;
  int? _tooltipIndex;
  Offset? _lastGlobalPosition;

  // Dikembalikan ke ketebalan donut awal.
  double get _stroke => widget.size * 0.17;

  int? get _paintSelectedIndex => _tooltipIndex ?? widget.selectedIndex;

  /// Mencari segmen berdasarkan posisi yang diketuk.
  /// Null jika yang diketuk lubang tengah atau bagian luar donut.
  int? _hitTest(Offset position) {
    final center = Offset(widget.size / 2, widget.size / 2);
    final dx = position.dx - center.dx;
    final dy = position.dy - center.dy;
    final distance = math.sqrt(dx * dx + dy * dy);

    final outer = widget.size / 2;
    final inner = outer - _stroke - 20;

    if (distance < inner || distance > outer + 12) return null;

    // Awal sudut dari jam 12, bergerak searah jarum jam.
    var angle = math.atan2(dy, dx) + math.pi / 2;
    if (angle < 0) angle += 2 * math.pi;

    final tappedPercent = angle / (2 * math.pi) * 100;
    var accumulatedPercent = 0.0;

    for (var i = 0; i < widget.segments.length; i++) {
      accumulatedPercent += widget.segments[i].percent;

      if (tappedPercent < accumulatedPercent) {
        return i;
      }
    }

    return null;
  }

  _TooltipPlacement? _computePlacement(Offset globalPosition) {
    final overlay = Overlay.of(context, rootOverlay: true);
    final renderObject = overlay.context.findRenderObject();

    if (renderObject is! RenderBox) return null;

    final overlaySize = renderObject.size;
    if (overlaySize.width < 80 || overlaySize.height < 110) return null;

    const popupHeight = 84.0;
    final popupWidth = math.min(224.0, overlaySize.width - 24).toDouble();

    final tapPosition = renderObject.globalToLocal(globalPosition);

    final maxLeft = math
        .max(12.0, overlaySize.width - popupWidth - 12)
        .toDouble();

    final left = (tapPosition.dx - popupWidth / 2)
        .clamp(12.0, maxLeft)
        .toDouble();

    final canShowAbove = tapPosition.dy - popupHeight - 14 >= 12;

    final desiredTop = canShowAbove
        ? tapPosition.dy - popupHeight - 14
        : tapPosition.dy + 14;

    final maxTop = math
        .max(12.0, overlaySize.height - popupHeight - 12)
        .toDouble();

    final top = desiredTop.clamp(12.0, maxTop).toDouble();

    const arrowMin = 22.0;
    final arrowMax = math.max(arrowMin, popupWidth - 22).toDouble();

    final arrowX = (tapPosition.dx - left).clamp(arrowMin, arrowMax).toDouble();

    return _TooltipPlacement(
      left: left,
      top: top,
      width: popupWidth,
      height: popupHeight,
      arrowX: arrowX,
      arrowOnTop: !canShowAbove,
    );
  }

  void _handleTap(TapUpDetails details) {
    final index = _hitTest(details.localPosition);

    if (index == null || index >= widget.segments.length) {
      _dismissTooltip();
      return;
    }

    // Ketuk segmen yang sama lagi untuk menutup popup.
    if (_tooltipIndex == index) {
      _dismissTooltip();
      return;
    }

    _showOrUpdateTooltip(index: index, globalPosition: details.globalPosition);
    widget.onSelect?.call(index);
  }

  void _showOrUpdateTooltip({
    required int index,
    required Offset globalPosition,
  }) {
    final placement = _computePlacement(globalPosition);
    if (placement == null) return;

    final alreadyOpen = _tooltipEntry != null;
    _tooltipIndex = index;
    _lastGlobalPosition = globalPosition;

    if (alreadyOpen) {
      _tooltipEntry!.markNeedsBuild();
      if (mounted) setState(() {});
      return;
    }

    final overlay = Overlay.of(context, rootOverlay: true);

    _tooltipEntry = OverlayEntry(
      builder: (_) {
        final activeIndex = _tooltipIndex;
        if (activeIndex == null ||
            activeIndex < 0 ||
            activeIndex >= widget.segments.length) {
          return const SizedBox.shrink();
        }

        final pos = _lastGlobalPosition ?? globalPosition;
        final currentPlacement = _computePlacement(pos) ?? placement;
        final segment = widget.segments[activeIndex];

        return Stack(
          children: [
            // Ketuk di luar popup untuk menutupnya.
            Positioned.fill(
              child: GestureDetector(
                behavior: HitTestBehavior.translucent,
                onTap: _dismissTooltip,
                child: const SizedBox.expand(),
              ),
            ),
            AnimatedPositioned(
              duration: const Duration(milliseconds: 180),
              curve: Curves.easeOutCubic,
              left: currentPlacement.left,
              top: currentPlacement.top,
              width: currentPlacement.width,
              height: currentPlacement.height,
              child: TweenAnimationBuilder<double>(
                tween: Tween<double>(begin: 0, end: 1),
                duration: const Duration(milliseconds: 170),
                curve: Curves.easeOutCubic,
                builder: (context, value, child) {
                  return Opacity(
                    opacity: value,
                    child: Transform.scale(
                      scale: 0.95 + (0.05 * value),
                      child: child,
                    ),
                  );
                },
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 140),
                  switchInCurve: Curves.easeOut,
                  switchOutCurve: Curves.easeIn,
                  transitionBuilder: (child, animation) {
                    return FadeTransition(
                      opacity: animation,
                      child: child,
                    );
                  },
                  child: _DonutTooltip(
                    key: ValueKey(
                      '$activeIndex-${segment.label}-${segment.amount}-${segment.percent}',
                    ),
                    segment: segment,
                    onTap: _dismissTooltip,
                    arrowOnTop: currentPlacement.arrowOnTop,
                    arrowX: currentPlacement.arrowX,
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );

    overlay.insert(_tooltipEntry!);

    if (mounted) setState(() {});
  }

  void _dismissTooltip() {
    _removeTooltipEntry();
    _lastGlobalPosition = null;

    if (mounted) {
      setState(() => _tooltipIndex = null);
    } else {
      _tooltipIndex = null;
    }

    widget.onSelect?.call(null);
  }

  void _removeTooltipEntry() {
    final entry = _tooltipEntry;
    _tooltipEntry = null;

    if (entry != null) {
      entry.remove();
      entry.dispose();
    }
  }

  @override
  void didUpdateWidget(covariant BudgetDonut oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (widget.selectedIndex != null &&
        widget.selectedIndex != oldWidget.selectedIndex &&
        widget.selectedIndex != _tooltipIndex) {
      final idx = widget.selectedIndex!;
      if (idx >= 0 && idx < widget.segments.length) {
        _tooltipIndex = idx;
        _tooltipEntry?.markNeedsBuild();
      }
    } else if (widget.selectedIndex == null &&
        oldWidget.selectedIndex != null &&
        _tooltipEntry != null) {
      _dismissTooltip();
    }
  }

  @override
  void dispose() {
    _removeTooltipEntry();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final selected = _paintSelectedIndex;

    final validSelectedIndex =
        selected != null && selected >= 0 && selected < widget.segments.length
        ? selected
        : null;

    return SizedBox(
      width: widget.size,
      height: widget.size,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapUp: _handleTap,
        child: Stack(
          alignment: Alignment.center,
          children: [
            CustomPaint(
              size: Size.square(widget.size),
              painter: _DonutPainter(
                segments: widget.segments,
                stroke: _stroke,
                selectedIndex: validSelectedIndex,
              ),
            ),

            // Teks tengah tetap menampilkan total.
            IgnorePointer(
              child: SizedBox(
                width: widget.size - _stroke * 2 - 16,
                child: _CenterText(
                  label: widget.centerLabel,
                  value: widget.centerValue,
                  valueSize: 20,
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
    required this.label,
    required this.value,
    required this.valueSize,
  });

  final String label;
  final String value;
  final double valueSize;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 10, color: AppColors.textSecondary),
        ),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            value,
            maxLines: 1,
            softWrap: false,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: valueSize,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
          ),
        ),
      ],
    );
  }
}

class _DonutTooltip extends StatelessWidget {
  const _DonutTooltip({
    super.key,
    required this.segment,
    required this.onTap,
    required this.arrowOnTop,
    required this.arrowX,
  });

  final DonutSegment segment;
  final VoidCallback onTap;
  final bool arrowOnTop;
  final double arrowX;

  @override
  Widget build(BuildContext context) {
    final borderRadius = BorderRadius.circular(14);

    return CustomPaint(
      painter: _DonutTooltipPainter(arrowOnTop: arrowOnTop, arrowX: arrowX),
      child: Padding(
        padding: EdgeInsets.only(
          top: arrowOnTop ? 8 : 0,
          bottom: arrowOnTop ? 0 : 8,
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            onTap: onTap,
            borderRadius: borderRadius,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 9,
                        height: 9,
                        decoration: BoxDecoration(
                          color: segment.color,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 7),
                      Expanded(
                        child: Text(
                          segment.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: segment.color.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          '${segment.percent}%',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            color: segment.color,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 5),
                  Row(
                    children: [
                      const Text(
                        'Jatah budget',
                        style: TextStyle(
                          fontSize: 10,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const Spacer(),
                      Flexible(
                        child: Text(
                          segment.amount,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.right,
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _DonutTooltipPainter extends CustomPainter {
  const _DonutTooltipPainter({required this.arrowOnTop, required this.arrowX});

  final bool arrowOnTop;
  final double arrowX;

  @override
  void paint(Canvas canvas, Size size) {
    const radius = 14.0;
    const arrowHeight = 8.0;
    const arrowHalfWidth = 9.0;

    const left = 0.5;
    final right = size.width - 0.5;

    final bodyTop = arrowOnTop ? arrowHeight : 0.5;
    final bodyBottom = arrowOnTop
        ? size.height - 0.5
        : size.height - arrowHeight;

    final safeArrowX = arrowX
        .clamp(radius + arrowHalfWidth, size.width - radius - arrowHalfWidth)
        .toDouble();

    final path = Path();

    if (arrowOnTop) {
      path
        ..moveTo(left + radius, bodyTop)
        ..lineTo(safeArrowX - arrowHalfWidth, bodyTop)
        ..lineTo(safeArrowX, 0.5)
        ..lineTo(safeArrowX + arrowHalfWidth, bodyTop)
        ..lineTo(right - radius, bodyTop)
        ..quadraticBezierTo(right, bodyTop, right, bodyTop + radius)
        ..lineTo(right, bodyBottom - radius)
        ..quadraticBezierTo(right, bodyBottom, right - radius, bodyBottom)
        ..lineTo(left + radius, bodyBottom)
        ..quadraticBezierTo(left, bodyBottom, left, bodyBottom - radius)
        ..lineTo(left, bodyTop + radius)
        ..quadraticBezierTo(left, bodyTop, left + radius, bodyTop)
        ..close();
    } else {
      path
        ..moveTo(left + radius, bodyTop)
        ..lineTo(right - radius, bodyTop)
        ..quadraticBezierTo(right, bodyTop, right, bodyTop + radius)
        ..lineTo(right, bodyBottom - radius)
        ..quadraticBezierTo(right, bodyBottom, right - radius, bodyBottom)
        ..lineTo(safeArrowX + arrowHalfWidth, bodyBottom)
        ..lineTo(safeArrowX, size.height - 0.5)
        ..lineTo(safeArrowX - arrowHalfWidth, bodyBottom)
        ..lineTo(left + radius, bodyBottom)
        ..quadraticBezierTo(left, bodyBottom, left, bodyBottom - radius)
        ..lineTo(left, bodyTop + radius)
        ..quadraticBezierTo(left, bodyTop, left + radius, bodyTop)
        ..close();
    }

    canvas.drawShadow(path, Colors.black.withValues(alpha: 0.16), 8, false);

    canvas.drawPath(
      path,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.fill,
    );

    canvas.drawPath(
      path,
      Paint()
        ..color = AppColors.inputBorder.withValues(alpha: 0.55)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1,
    );
  }

  @override
  bool shouldRepaint(covariant _DonutTooltipPainter oldDelegate) {
    return oldDelegate.arrowOnTop != arrowOnTop || oldDelegate.arrowX != arrowX;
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

  static const _grow = 6.0;

  @override
  void paint(Canvas canvas, Size size) {
    // Dipertahankan seperti donut awal.
    final inset = (stroke + _grow) / 2;

    final rect = Rect.fromLTWH(
      inset,
      inset,
      size.width - inset * 2,
      size.height - inset * 2,
    );

    final paint = Paint()
      ..style = PaintingStyle.stroke
      // Ujung segmen datar, seperti gambar kedua.
      ..strokeCap = StrokeCap.butt;

    // Lingkaran dasar untuk jatah yang belum dialokasikan.
    paint
      ..strokeWidth = stroke
      ..color = AppColors.primarySoft;

    canvas.drawArc(rect, 0, 2 * math.pi, false, paint);

    const gap = 0.035;
    var start = -math.pi / 2;
    final hasSelection = selectedIndex != null;

    for (var i = 0; i < segments.length; i++) {
      final segment = segments[i];
      final sweep = segment.percent / 100 * 2 * math.pi;

      if (sweep > 0) {
        final isSelected = i == selectedIndex;

        paint
          ..strokeWidth = isSelected ? stroke + _grow : stroke
          ..color = hasSelection && !isSelected
              ? segment.color.withValues(alpha: 0.4)
              : segment.color;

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
  bool shouldRepaint(covariant _DonutPainter oldDelegate) {
    return oldDelegate.selectedIndex != selectedIndex ||
        oldDelegate.stroke != stroke ||
        !listEquals(oldDelegate.segments, segments);
  }
}