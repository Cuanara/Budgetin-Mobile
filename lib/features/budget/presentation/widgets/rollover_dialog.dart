import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/formatter.dart';
import '../../../savings/domain/entities/savings_target.dart';
import '../../domain/entities/rollover.dart';

/// Dialog "Budget bulananmu masih tersisa".
/// Mengembalikan [RolloverRequest], atau null kalau ditutup.
Future<RolloverRequest?> showRolloverDialog(
  BuildContext context, {
  required RolloverCheck check,
  required List<SavingsTarget> targets,
}) {
  return showDialog<RolloverRequest>(
    context: context,
    barrierColor: Colors.black54,
    builder: (_) => _RolloverDialog(check: check, targets: targets),
  );
}

class _RolloverDialog extends StatefulWidget {
  const _RolloverDialog({required this.check, required this.targets});

  final RolloverCheck check;
  final List<SavingsTarget> targets;

  @override
  State<_RolloverDialog> createState() => _RolloverDialogState();
}

class _RolloverDialogState extends State<_RolloverDialog> {
  final _portal = OverlayPortalController();
  final _link = LayerLink();
  bool _open = false;

  String _labelOf(SavingsTarget t) =>
      t.isWishlist ? '${t.name} (Wishlist)' : t.name;

  void _toggleMenu() {
    if (_portal.isShowing) {
      _portal.hide();
    } else {
      _portal.show();
    }
    setState(() => _open = _portal.isShowing);
  }

  void _closeMenu() {
    if (_portal.isShowing) _portal.hide();
    if (mounted) setState(() => _open = false);
  }

  void _pickNextMonth() {
    Navigator.of(context).pop(
      RolloverRequest(
        destination: RolloverDestination.nextMonth,
        label: 'Budget Bulan Depan',
        sourceMonth: widget.check.month,
        sourceYear: widget.check.year,
      ),
    );
  }

  void _pickSavings(SavingsTarget target) {
    _closeMenu();
    Navigator.of(context).pop(
      RolloverRequest(
        destination: RolloverDestination.savings,
        savingsGoalId: target.id,
        label: _labelOf(target),
        sourceMonth: widget.check.month,
        sourceYear: widget.check.year,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final check = widget.check;
    final month = monthName(check.month);

    return Dialog(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 360),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 56,
                  height: 56,
                  decoration: const BoxDecoration(
                    color: AppColors.primarySoft,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.notifications_none,
                    size: 24,
                    color: AppColors.primary,
                  ),
                ),
              ),
              const SizedBox(height: 14),
              const Text(
                'Budget bulananmu masih tersisa',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Bulan $month sudah berakhir, alokasikan sisa budget bulan $month ini',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 11,
                  height: 1.4,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.fieldFill,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Total Sisa Budget',
                      style: TextStyle(
                        fontSize: 11,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      Formatter.rupiah(check.remaining, dot: true),
                      style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w800,
                        color: AppColors.primary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              _AmountRow(
                label: 'Total Budget\nBulan $month',
                value: Formatter.rupiah(check.income, dot: true),
              ),
              const SizedBox(height: 6),
              _AmountRow(
                label: 'Terpakai',
                value: Formatter.rupiah(check.used, dot: true),
                valueColor: AppColors.success,
              ),
              const SizedBox(height: 16),
              const Text(
                'Pilih pengalokasian Dana',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 11, color: AppColors.primary),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: _ChoiceButton(
                      label: 'Budget Bulan\nDepan',
                      onTap: _pickNextMonth,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: CompositedTransformTarget(
                      link: _link,
                      child: OverlayPortal(
                        controller: _portal,
                        overlayChildBuilder: (_) => _buildMenu(),
                        child: _ChoiceButton(
                          label: 'Tabungan',
                          highlighted: _open,
                          onTap: _toggleMenu,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Dropdown tujuan tabungan (diambil dari target tabungan yang sudah ada).
  Widget _buildMenu() {
    return Stack(
      children: [
        // Tap di luar menu = tutup.
        Positioned.fill(
          child: GestureDetector(
            behavior: HitTestBehavior.translucent,
            onTap: _closeMenu,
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
                width: 190,
                constraints: const BoxConstraints(maxHeight: 220),
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.inputBorder),
                ),
                child: widget.targets.isEmpty
                    ? const Padding(
                        padding: EdgeInsets.all(10),
                        child: Text(
                          'Belum ada target tabungan.',
                          style: TextStyle(
                            fontSize: 11,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      )
                    : SingleChildScrollView(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            for (final t in widget.targets)
                              _TargetOption(
                                label: _labelOf(t),
                                onTap: () => _pickSavings(t),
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

class _AmountRow extends StatelessWidget {
  const _AmountRow({
    required this.label,
    required this.value,
    this.valueColor = AppColors.textPrimary,
  });

  final String label;
  final String value;
  final Color valueColor;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 11,
              height: 1.3,
              color: AppColors.textPrimary,
            ),
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: valueColor,
          ),
        ),
      ],
    );
  }
}

class _ChoiceButton extends StatelessWidget {
  const _ChoiceButton({
    required this.label,
    required this.onTap,
    this.highlighted = false,
  });

  final String label;
  final VoidCallback onTap;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: highlighted ? AppColors.unreadBg : AppColors.fieldFill,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          height: 56,
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: highlighted ? AppColors.primary : AppColors.inputBorder,
            ),
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 12,
              height: 1.25,
              fontWeight: FontWeight.w800,
              color: AppColors.primary,
            ),
          ),
        ),
      ),
    );
  }
}

class _TargetOption extends StatelessWidget {
  const _TargetOption({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          width: double.infinity,
          alignment: Alignment.centerLeft,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
        ),
      ),
    );
  }
}
