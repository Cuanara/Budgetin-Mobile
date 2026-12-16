// lib/shared/widgets/animated_success_check.dart

import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';

/// Ikon sukses beranimasi:
/// 1. Lingkaran hijau membesar dari titik kecil sampai ukuran penuh.
/// 2. Setelah lingkaran penuh, tanda centang ikut membesar dari kecil.
class AnimatedSuccessCheck extends StatefulWidget {
  const AnimatedSuccessCheck({
    super.key,
    this.size = 72,
    this.color = AppColors.success,
    this.startDelay = const Duration(milliseconds: 200),
  });

  /// Diameter lingkaran.
  final double size;
  final Color color;

  /// Jeda sebelum animasi mulai (supaya transisi halaman selesai dulu).
  final Duration startDelay;

  @override
  State<AnimatedSuccessCheck> createState() => _AnimatedSuccessCheckState();
}

class _AnimatedSuccessCheckState extends State<AnimatedSuccessCheck>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _circle;
  late final Animation<double> _check;

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1300),
    );

    // Tahap 1 (0% - 55%): lingkaran membesar halus.
    _circle = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.0, 0.55, curve: Curves.easeOutCubic),
    );

    // Tahap 2 (55% - 100%): centang membesar, sedikit memantul di akhir.
    _check = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.55, 1.0, curve: Curves.easeOutBack),
    );

    Future<void>.delayed(widget.startDelay, () {
      if (mounted) _controller.forward();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: SizedBox(
        width: widget.size,
        height: widget.size,
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, _) {
            return Transform.scale(
              scale: _circle.value,
              child: Container(
                decoration: BoxDecoration(
                  color: widget.color,
                  shape: BoxShape.circle,
                ),
                child: Transform.scale(
                  scale: _check.value,
                  child: CustomPaint(
                    size: Size.square(widget.size),
                    painter: const _CheckPainter(),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _CheckPainter extends CustomPainter {
  const _CheckPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(size.width * 0.29, size.height * 0.51)
      ..lineTo(size.width * 0.44, size.height * 0.66)
      ..lineTo(size.width * 0.73, size.height * 0.34);

    final paint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.width * 0.07
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _CheckPainter oldDelegate) => false;
}