import 'dart:async';
import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../shared/widgets/animated_success_check.dart';

Future<void> showWishlistFulfilledDialog(
  BuildContext context, {
  required String wishlistName,
  Duration autoDismissDuration = const Duration(seconds: 3),
  VoidCallback? onBackToWishlist,
}) async {
  await showGeneralDialog<void>(
    context: context,
    barrierDismissible: false,
    barrierLabel: 'Tutup',
    barrierColor: Colors.black38,
    transitionDuration: const Duration(milliseconds: 450),
    pageBuilder: (dialogContext, _, __) {
      return _WishlistFulfilledDialog(
        wishlistName: wishlistName,
        autoDismissDuration: autoDismissDuration,
        onBackToWishlist: onBackToWishlist,
      );
    },
    transitionBuilder: (_, animation, __, child) {
      final curved = CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutCubic,
        reverseCurve: Curves.easeInCubic,
      );

      return FadeTransition(
        opacity: curved,
        child: ScaleTransition(
          scale: Tween<double>(
            begin: 0.90,
            end: 1.0,
          ).animate(curved),
          child: child,
        ),
      );
    },
  );
}

class _WishlistFulfilledDialog extends StatefulWidget {
  const _WishlistFulfilledDialog({
    required this.wishlistName,
    required this.autoDismissDuration,
    this.onBackToWishlist,
  });

  final String wishlistName;
  final Duration autoDismissDuration;
  final VoidCallback? onBackToWishlist;

  @override
  State<_WishlistFulfilledDialog> createState() => _WishlistFulfilledDialogState();
}

class _WishlistFulfilledDialogState extends State<_WishlistFulfilledDialog> {
  Timer? _timer;
  bool _handledExit = false;

  void _finishAndReturn() {
    if (_handledExit) return;
    _handledExit = true;
    _timer?.cancel();

    if (!mounted) return;
    final navigator = Navigator.of(context);
    if (navigator.canPop()) {
      navigator.pop();
    }

    if (widget.onBackToWishlist != null) {
      widget.onBackToWishlist!.call();
    } else if (navigator.canPop()) {
      navigator.pop();
    }
  }

  @override
  void initState() {
    super.initState();
    _timer = Timer(widget.autoDismissDuration, _finishAndReturn);
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cleanName = widget.wishlistName.trim().isEmpty
        ? 'Wishlist'
        : widget.wishlistName.trim();

    return BackdropFilter(
      filter: ImageFilter.blur(sigmaX: 5, sigmaY: 5),
      child: PopScope(
        canPop: false,
        child: Dialog(
          backgroundColor: Colors.transparent,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          insetPadding: const EdgeInsets.symmetric(
            horizontal: 24,
            vertical: 24,
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 340),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(20, 22, 20, 20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(
                  color: const Color(0xFFE6ECE8),
                ),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x1F000000),
                    blurRadius: 24,
                    offset: Offset(0, 10),
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Center(
                    child: AnimatedSuccessCheck(
                      size: 52,
                      color: AppColors.success,
                      repeat: false,
                    ),
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    'Wishlist terwujud!',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 20,
                      height: 1.2,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Selamat, $cleanName sudah jadi milikmu.',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 12,
                      height: 1.35,
                      color: AppColors.textPrimary,
                    ),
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