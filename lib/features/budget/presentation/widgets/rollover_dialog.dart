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
  bool _showSavingsTargets = false;
  String? _selectedTargetId;

  String _labelOf(SavingsTarget t) =>
      t.isWishlist ? '${t.name} (Wishlist)' : t.name;

  @override
  void initState() {
    super.initState();
    if (widget.targets.isNotEmpty) {
      _selectedTargetId = widget.targets.first.id;
    }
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

  void _toggleSavingsSection() {
    setState(() {
      _showSavingsTargets = !_showSavingsTargets;
      if (_showSavingsTargets &&
          _selectedTargetId == null &&
          widget.targets.isNotEmpty) {
        _selectedTargetId = widget.targets.first.id;
      }
    });
  }

  void _confirmSavingsAllocation() {
    SavingsTarget? chosen;
    for (final t in widget.targets) {
      if (t.id == _selectedTargetId) {
        chosen = t;
        break;
      }
    }
    chosen ??= widget.targets.isNotEmpty ? widget.targets.first : null;
    if (chosen == null) return;

    Navigator.of(context).pop(
      RolloverRequest(
        destination: RolloverDestination.savings,
        savingsGoalId: chosen.id,
        label: _labelOf(chosen),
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
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Sisa budget bulan $month akan dialokasikan ke mana?',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.primarySoft.withValues(alpha: 0.45),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Column(
                  children: [
                    Text(
                      'Sisa budget bulan $month',
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      Formatter.rupiah(check.remaining, dot: true),
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        color: AppColors.primary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                height: 44,
                child: ElevatedButton(
                  onPressed: _pickNextMonth,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: const StadiumBorder(),
                  ),
                  child: const Text(
                    'Budget Bulan Depan',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                height: 44,
                child: OutlinedButton(
                  onPressed: widget.targets.isEmpty ? null : _toggleSavingsSection,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.primary,
                    side: const BorderSide(color: AppColors.primary),
                    shape: const StadiumBorder(),
                  ),
                  child: const Text(
                    'Tabungan',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                  ),
                ),
              ),
              if (_showSavingsTargets && widget.targets.isNotEmpty) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(
                    color: AppColors.fieldFill,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      isExpanded: true,
                      value: _selectedTargetId,
                      items: [
                        for (final t in widget.targets)
                          DropdownMenuItem<String>(
                            value: t.id,
                            child: Text(
                              _labelOf(t),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ),
                      ],
                      onChanged: (val) => setState(() => _selectedTargetId = val),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  height: 42,
                  child: ElevatedButton(
                    onPressed: _confirmSavingsAllocation,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: const StadiumBorder(),
                    ),
                    child: const Text(
                      'Alokasikan ke Tabungan',
                      style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}