import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/formatter.dart';
import '../../../../core/utils/money_utils.dart';
import '../../domain/entities/savings_target.dart';

const _quickAmounts = [100000, 250000, 500000];

class DepositRequest {
  const DepositRequest(this.targetId, this.amount);

  final String targetId;
  final int amount;
}

/// Null kalau dibatalkan.
Future<DepositRequest?> showDepositDialog(
  BuildContext context, {
  required List<SavingsTarget> targets,
  required int balance,
  String? initialTargetId,
}) {
  return showDialog<DepositRequest>(
    context: context,
    barrierColor: Colors.black54,
    builder: (_) => _DepositDialog(
      targets: targets,
      balance: balance,
      initialTargetId: initialTargetId,
    ),
  );
}

class _DepositDialog extends StatefulWidget {
  const _DepositDialog({
    required this.targets,
    required this.balance,
    this.initialTargetId,
  });

  final List<SavingsTarget> targets;
  final int balance;
  final String? initialTargetId;

  @override
  State<_DepositDialog> createState() => _DepositDialogState();
}

class _DepositDialogState extends State<_DepositDialog> {
  final _amountC = TextEditingController();
  late String? _targetId =
      widget.initialTargetId ??
      (widget.targets.isEmpty ? null : widget.targets.first.id);

  /// Aktif setelah user menekan "Setor sekarang" dengan saldo kurang.
  bool _insufficient = false;
  String? _error;

  int get _amount => int.tryParse(_amountC.text.replaceAll('.', '')) ?? 0;

  SavingsTarget? get _target {
    for (final t in widget.targets) {
      if (t.id == _targetId) return t;
    }
    return null;
  }

  @override
  void dispose() {
    _amountC.dispose();
    super.dispose();
  }

  void _setQuick(int value) {
    final text = groupThousands(value);
    _amountC.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
    setState(() => _error = null);
  }

  void _submit() {
    if (_target == null) {
      setState(() => _error = 'Pilih target tujuan');
      return;
    }
    if (_amount <= 0) {
      setState(() => _error = 'Jumlah setoran wajib diisi');
      return;
    }
    if (_amount > widget.balance) {
      setState(() {
        _insufficient = true;
        _error = null;
      });
      return;
    }
    Navigator.of(context).pop(DepositRequest(_target!.id, _amount));
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 360),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(18, 18, 18, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Setor ke target',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                  InkWell(
                    onTap: () => Navigator.of(context).pop(),
                    customBorder: const CircleBorder(),
                    child: Container(
                      width: 28,
                      height: 28,
                      decoration: const BoxDecoration(
                        color: AppColors.primarySoft,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.close, size: 16),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              if (_insufficient) _buildInsufficient() else _buildNormal(),
            ],
          ),
        ),
      ),
    );
  }

  // ------------------------------------------------------------ tampilan biasa

  Widget _buildNormal() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _Label('Target tujuan'),
        _TargetSelect(
          targets: widget.targets,
          value: _targetId,
          onChanged: (v) => setState(() {
            _targetId = v;
            _error = null;
          }),
        ),
        const SizedBox(height: 12),
        const _Label('Jumlah setoran'),
        _amountField(),
        const SizedBox(height: 8),
        Row(
          children: [
            for (final q in _quickAmounts) ...[
              Expanded(
                child: _QuickChip(
                  label: 'Rp ${groupThousands(q)}',
                  onTap: () => _setQuick(q),
                  selected: _amount == q,
                ),
              ),
              if (q != _quickAmounts.last) const SizedBox(width: 6),
            ],
          ],
        ),
        const SizedBox(height: 8),
        Text.rich(
          TextSpan(
            text: 'Saldo tersedia: ',
            style: const TextStyle(
              fontSize: 10,
              color: AppColors.textSecondary,
            ),
            children: [
              TextSpan(
                text: Formatter.rupiah(widget.balance, dot: true),
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
        ),
        if (_error != null)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(
              _error!,
              style: const TextStyle(fontSize: 10, color: AppColors.expense),
            ),
          ),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              child: SizedBox(
                height: 44,
                child: OutlinedButton(
                  onPressed: () => Navigator.of(context).pop(),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.textPrimary,
                    side: const BorderSide(color: AppColors.inputBorder),
                    shape: const StadiumBorder(),
                  ),
                  child: const Text(
                    'Batal',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              flex: 2,
              child: SizedBox(
                height: 44,
                child: ElevatedButton(
                  onPressed: _submit,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: const StadiumBorder(),
                  ),
                  child: const Text(
                    'Setor sekarang',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  // ------------------------------------------------------------ saldo kurang

  Widget _buildInsufficient() {
    final t = _target;
    final lack = _amount - widget.balance;
    final short = lack > 0;

    final info = t == null
        ? ''
        : t.hasTarget
        ? '${Formatter.rupiah(t.saved, dot: true)} dari ${Formatter.rupiah(t.target!, dot: true)}'
        : '${Formatter.rupiah(t.saved, dot: true)} terkumpul';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: AppColors.unreadBg,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: [
              Container(
                width: 30,
                height: 30,
                decoration: const BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.shield_outlined,
                  size: 16,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      t?.name ?? '-',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    Text(
                      info,
                      style: const TextStyle(
                        fontSize: 10,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        const _Label('Jumlah setoran'),
        _amountField(),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: AppColors.fieldFill,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: [
              const Icon(
                Icons.account_balance_wallet_outlined,
                size: 18,
                color: AppColors.textPrimary,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Saldo dompet',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    Text(
                      Formatter.rupiah(widget.balance, dot: true),
                      style: const TextStyle(
                        fontSize: 10,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: short ? AppColors.expenseSoft : AppColors.primarySoft,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      short ? Icons.error_outline : Icons.check_circle_outline,
                      size: 12,
                      color: short ? AppColors.expense : AppColors.success,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      short ? 'Saldo kurang' : 'Cukup',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: short ? AppColors.expense : AppColors.success,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        if (short) ...[
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AppColors.expenseSoft,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppColors.errorBorder),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.error_outline,
                  size: 14,
                  color: AppColors.expense,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Saldo dompet kurang ${Formatter.rupiah(lack, dot: true)} untuk setoran ini. '
                    'Kurangi jumlah atau pilih sumber dana lain.',
                    style: const TextStyle(
                      fontSize: 10,
                      height: 1.4,
                      color: AppColors.expense,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              flex: 3,
              child: SizedBox(
                height: 44,
                child: OutlinedButton(
                  onPressed: widget.balance > 0 && t != null
                      ? () =>
                            Navigator.of(context)
                                .pop(DepositRequest(t.id, widget.balance))
                      : null,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.textPrimary,
                    side: const BorderSide(color: AppColors.inputBorder),
                    shape: const StadiumBorder(),
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                  ),
                  child: Text(
                    'Setor ${Formatter.rupiah(widget.balance, dot: true)} saja',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              flex: 2,
              child: SizedBox(
                height: 44,
                child: ElevatedButton(
                  onPressed: (!short && _amount > 0 && t != null)
                      ? () =>
                            Navigator.of(context)
                                .pop(DepositRequest(t.id, _amount))
                      : null,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    disabledBackgroundColor: AppColors.inputBorder,
                    disabledForegroundColor: AppColors.textSecondary,
                    elevation: 0,
                    shape: const StadiumBorder(),
                  ),
                  child: const Text(
                    'Setor',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _amountField() {
    return TextField(
      controller: _amountC,
      keyboardType: TextInputType.number,
      inputFormatters: [ThousandsInputFormatter()],
      onChanged: (_) => setState(() => _error = null),
      style: const TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.w800,
        color: AppColors.textPrimary,
      ),
      decoration: _decoration(hint: '0', prefixText: 'Rp '),
    );
  }
}

// ---------------------------------------------------------------------------
// Dropdown target tujuan (menu overlay, item terpilih berlatar hijau)
// ---------------------------------------------------------------------------

class _TargetSelect extends StatefulWidget {
  const _TargetSelect({
    required this.targets,
    required this.value,
    required this.onChanged,
  });

  final List<SavingsTarget> targets;
  final String? value;
  final ValueChanged<String?> onChanged;

  @override
  State<_TargetSelect> createState() => _TargetSelectState();
}

class _TargetSelectState extends State<_TargetSelect> {
  final _portal = OverlayPortalController();
  final _link = LayerLink();
  bool _open = false;

  String _labelOf(SavingsTarget t) =>
      t.isWishlist ? '${t.name} (Wishlist)' : t.name;

  void _toggle() {
    if (_portal.isShowing) {
      _portal.hide();
    } else {
      _portal.show();
    }
    setState(() => _open = _portal.isShowing);
  }

  void _close() {
    if (_portal.isShowing) _portal.hide();
    if (mounted) setState(() => _open = false);
  }

  @override
  Widget build(BuildContext context) {
    SavingsTarget? selected;
    for (final t in widget.targets) {
      if (t.id == widget.value) {
        selected = t;
        break;
      }
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;

        return CompositedTransformTarget(
          link: _link,
          child: OverlayPortal(
            controller: _portal,
            overlayChildBuilder: (_) => _buildMenu(width),
            child: Material(
              color: AppColors.fieldFill,
              borderRadius: BorderRadius.circular(10),
              child: InkWell(
                onTap: _toggle,
                borderRadius: BorderRadius.circular(10),
                child: Container(
                  height: 44,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: _open ? AppColors.primary : Colors.transparent,
                    ),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          selected == null ? 'Pilih target' : _labelOf(selected),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12,
                            color: selected == null
                                ? AppColors.textSecondary
                                : AppColors.textPrimary,
                          ),
                        ),
                      ),
                      Icon(
                        _open
                            ? Icons.keyboard_arrow_up
                            : Icons.keyboard_arrow_down,
                        size: 18,
                        color: AppColors.textSecondary,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildMenu(double width) {
    return Stack(
      children: [
        // Tap di luar menu = tutup.
        Positioned.fill(
          child: GestureDetector(
            behavior: HitTestBehavior.translucent,
            onTap: _close,
          ),
        ),
        CompositedTransformFollower(
          link: _link,
          targetAnchor: Alignment.bottomLeft,
          followerAnchor: Alignment.topLeft,
          offset: const Offset(0, 6),
          child: Align(
            alignment: Alignment.topLeft,
            child: SizedBox(
              width: width,
              child: Material(
                color: Colors.white,
                elevation: 8,
                shadowColor: const Color(0x33000000),
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  padding: const EdgeInsets.all(6),
                  constraints: const BoxConstraints(maxHeight: 240),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFFE7EAE7)),
                  ),
                  child: widget.targets.isEmpty
                      ? const Padding(
                          padding: EdgeInsets.all(8),
                          child: Text(
                            'Tidak ada pilihan',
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
                                  selected: t.id == widget.value,
                                  onTap: () {
                                    // Tutup dulu sebelum parent rebuild.
                                    _close();
                                    widget.onChanged(t.id);
                                  },
                                ),
                            ],
                          ),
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

class _TargetOption extends StatelessWidget {
  const _TargetOption({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 1),
      child: Material(
        color: selected ? const Color(0xFFE7F4E8) : Colors.transparent,
        borderRadius: BorderRadius.circular(9),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(9),
          child: Container(
            width: double.infinity,
            alignment: Alignment.centerLeft,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.left,
              style: TextStyle(
                fontSize: 12,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                color: selected
                    ? const Color(0xFF164D39)
                    : AppColors.textPrimary,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Label extends StatelessWidget {
  const _Label(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 4),
    child: Text(
      text,
      style: const TextStyle(
        fontSize: 10,
        fontWeight: FontWeight.w500,
        color: AppColors.textPrimary,
      ),
    ),
  );
}

class _QuickChip extends StatelessWidget {
  const _QuickChip({
    required this.label,
    required this.onTap,
    this.selected = false,
  });

  final String label;
  final VoidCallback onTap;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AppColors.primary : AppColors.fieldFill,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w600,
              color: selected ? Colors.white : AppColors.textPrimary,
            ),
          ),
        ),
      ),
    );
  }
}

InputDecoration _decoration({String? hint, String? prefixText}) {
  OutlineInputBorder border(Color c) => OutlineInputBorder(
    borderRadius: BorderRadius.circular(10),
    borderSide: BorderSide(color: c),
  );

  return InputDecoration(
    hintText: hint,
    hintStyle: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
    prefixText: prefixText,
    prefixStyle: const TextStyle(
      fontSize: 14,
      fontWeight: FontWeight.w700,
      color: AppColors.textPrimary,
    ),
    filled: true,
    fillColor: AppColors.fieldFill,
    isDense: true,
    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
    border: border(Colors.transparent),
    enabledBorder: border(Colors.transparent),
    focusedBorder: border(AppColors.primary),
  );
}