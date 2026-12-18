import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';

class AnimatedSuccessCheck extends StatefulWidget {
  const AnimatedSuccessCheck({
    super.key,
    this.size = 72,
    this.color = AppColors.success,
    this.startDelay = const Duration(milliseconds: 200),
    this.repeat = true,
    this.repeatInterval = const Duration(milliseconds: 750),
  });

  /// Diameter lingkaran.
  final double size;
  final Color color;

  /// Jeda sebelum animasi mulai (supaya transisi halaman selesai dulu).
  final Duration startDelay;

  /// Apakah animasi diulang terus selama widget masih aktif.
  final bool repeat;

  /// Jeda setelah satu putaran selesai sebelum diulang.
  final Duration repeatInterval;

  @override
  State<AnimatedSuccessCheck> createState() => _AnimatedSuccessCheckState();
}

class _AnimatedSuccessCheckState extends State<AnimatedSuccessCheck>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _circle;
  late final Animation<double> _check;
  bool _isDisposed = false;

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

    _startAnimation();
  }

  Future<void> _startAnimation() async {
    if (widget.startDelay > Duration.zero) {
      await Future<void>.delayed(widget.startDelay);
    }

    if (_isDisposed || !mounted) return;

    do {
      try {
        await _controller.forward(from: 0.0).orCancel;
      } on TickerCanceled {
        break;
      }

      if (!widget.repeat || _isDisposed || !mounted) break;

      await Future<void>.delayed(widget.repeatInterval);
    } while (!_isDisposed && mounted && widget.repeat);
  }

  @override
  void dispose() {
    _isDisposed = true;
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