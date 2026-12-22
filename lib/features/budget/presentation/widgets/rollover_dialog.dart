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
                    child: _ChoiceButton(
                      label: 'Tabungan',
                      highlighted: _showSavingsTargets,
                      onTap: _toggleSavingsSection,
                    ),
                  ),
                ],
              ),
              if (_showSavingsTargets) ...[
                const SizedBox(height: 14),
                const Text(
                  'Alokasikan ke',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 8),
                if (widget.targets.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 8),
                    child: Text(
                      'Belum ada target tabungan.',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  )
                else ...[
                  for (var i = 0; i < widget.targets.length; i++) ...[
                    if (i > 0) const SizedBox(height: 8),
                    _TargetRadioCard(
                      label: _labelOf(widget.targets[i]),
                      selected: widget.targets[i].id == _selectedTargetId,
                      onTap: () {
                        setState(() {
                          _selectedTargetId = widget.targets[i].id;
                        });
                      },
                    ),
                  ],
                  const SizedBox(height: 14),
                  SizedBox(
                    height: 44,
                    child: ElevatedButton(
                      onPressed: _confirmSavingsAllocation,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: const StadiumBorder(),
                      ),
                      child: const Text(
                        'Alokasikan Sisa Budget',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ],
          ),
        ),
      ),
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
      color: highlighted ? const Color(0xFFE7F4E8) : const Color(0xFFF6F7F6),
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
              color: highlighted
                  ? const Color(0xFF9AC9A6)
                  : AppColors.inputBorder,
              width: highlighted ? 1.5 : 1,
            ),
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 14,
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

class _TargetRadioCard extends StatelessWidget {
  const _TargetRadioCard({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final borderColor = selected
        ? const Color(0xFF9AC9A6)
        : const Color(0xFFE5EAE6);
    final fillColor = selected
        ? const Color(0xFFE7F4E8)
        : const Color(0xFFF6F7F6);

    return Material(
      color: fillColor,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: borderColor, width: selected ? 1.5 : 1),
          ),
          child: Row(
            children: [
              Container(
                width: 18,
                height: 18,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: selected
                        ? AppColors.primary
                        : const Color(0xFF8A948E),
                    width: 1.8,
                  ),
                ),
                alignment: Alignment.center,
                child: selected
                    ? Container(
                        width: 9,
                        height: 9,
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          color: AppColors.primary,
                        ),
                      )
                    : null,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}