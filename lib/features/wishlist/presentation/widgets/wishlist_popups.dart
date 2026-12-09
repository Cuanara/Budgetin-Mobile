import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/formatter.dart';
import '../../domain/entities/wishlist.dart';

enum EnoughResult { buy, later }

/// Popup 1. true = Jadi, false = Tidak, null = ditutup tanpa memilih.
Future<bool?> showDelayEndedDialog(
  BuildContext context, {
  required Wishlist item,
}) {
  return showDialog<bool>(
    context: context,
    barrierColor: Colors.black54,
    builder: (ctx) => _PopupShell(
      icon: Icons.notifications_none,
      iconBg: AppColors.warningSoft,
      iconColor: AppColors.warning,
      title: 'Masa tunda berakhir',
      subtitle: 'Sudah ${item.delayDays} hari sejak kamu menyimpan barang ini.',
      children: [
        _ItemCard(item: item),
        const SizedBox(height: 14),
        const Text(
          'Setelah masa tunda untuk memutuskan, apa kamu masih menginginkannya?',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 11,
            height: 1.4,
            color: AppColors.textSecondary,
          ),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: _OutlineBtn(
                label: 'Tidak',
                onTap: () => Navigator.of(ctx).pop(false),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _FilledBtn(
                label: 'Masih',
                onTap: () => Navigator.of(ctx).pop(true),
              ),
            ),
          ],
        ),
      ],
    ),
  );
}

/// Popup 2: saldo cukup.
Future<EnoughResult?> showBalanceEnoughDialog(
  BuildContext context, {
  required Wishlist item,
  required int balance,
}) {
  final left = balance - item.targetAmount;

  return showDialog<EnoughResult>(
    context: context,
    barrierColor: Colors.black54,
    builder: (ctx) => _PopupShell(
      icon: Icons.check,
      iconBg: AppColors.primarySoft,
      iconColor: AppColors.success,
      title: 'Saldo kamu cukup!',
      subtitle: 'Barang ini bisa langsung dibeli dari tabunganmu.',
      children: [
        _ItemCard(item: item),
        const SizedBox(height: 14),
        _InfoRow(
          label: 'Saldo tabungan',
          value: Formatter.rupiah(balance, dot: true),
        ),
        const SizedBox(height: 6),
        _InfoRow(
          label: 'Sisa setelah beli',
          value: Formatter.rupiah(left < 0 ? 0 : left, dot: true),
        ),
        const SizedBox(height: 16),
        _FilledBtn(
          label: 'Arahkan ke Link Pembelian',
          onTap: () => Navigator.of(ctx).pop(EnoughResult.buy),
        ),
        const SizedBox(height: 4),
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(EnoughResult.later),
          style: TextButton.styleFrom(
            foregroundColor: AppColors.textSecondary,
          ),
          child: const Text(
            'Nanti dulu',
            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
          ),
        ),
      ],
    ),
  );
}

/// Popup 3: saldo belum cukup.
/// Mengembalikan nilai toggle "Kabari aku" kalau menekan tombol, null kalau ditutup.
Future<bool?> showBalanceNotEnoughDialog(
  BuildContext context, {
  required Wishlist item,
  required int balance,
  required int suggestionDays,
  bool initialRemind = true,
}) {
  return showDialog<bool>(
    context: context,
    barrierColor: Colors.black54,
    builder: (_) => _NotEnoughDialog(
      item: item,
      balance: balance,
      suggestionDays: suggestionDays,
      initialRemind: initialRemind,
    ),
  );
}

class _NotEnoughDialog extends StatefulWidget {
  const _NotEnoughDialog({
    required this.item,
    required this.balance,
    required this.suggestionDays,
    required this.initialRemind,
  });

  final Wishlist item;
  final int balance;
  final int suggestionDays;
  final bool initialRemind;

  @override
  State<_NotEnoughDialog> createState() => _NotEnoughDialogState();
}

class _NotEnoughDialogState extends State<_NotEnoughDialog> {
  late bool _remind = widget.initialRemind;

  @override
  Widget build(BuildContext context) {
    final target = widget.item.targetAmount;
    final shortfall = (target - widget.balance).clamp(0, target).toInt();
    final progress =
        target <= 0 ? 0.0 : (widget.balance / target).clamp(0.0, 1.0);
    final percent = (progress * 100).floor();
    final perDay = (shortfall / widget.suggestionDays).ceil();

    return _PopupShell(
      icon: Icons.monetization_on_outlined,
      iconBg: AppColors.warningSoft,
      iconColor: AppColors.warning,
      title: 'Saldo belum cukup',
      subtitle: 'Nabung dulu ya, sebentar lagi kamu sampai.',
      children: [
        _ItemCard(item: widget.item),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: LinearProgressIndicator(
                  value: progress,
                  minHeight: 8,
                  backgroundColor: AppColors.primarySoft,
                  valueColor: const AlwaysStoppedAnimation(AppColors.success),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: AppColors.primary,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                '$percent%',
                style: const TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: Text(
                'Saldo ${Formatter.rupiah(widget.balance, dot: true)}',
                style: const TextStyle(
                  fontSize: 11,
                  color: AppColors.textSecondary,
                ),
              ),
            ),
            Text(
              'Kurang ${Formatter.rupiah(shortfall, dot: true)}',
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: AppColors.fieldFill,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Text(
            'Saran: sisihkan sekitar Rp ${_compact(perDay)} per hari '
            'selama ${widget.suggestionDays} hari.',
            style: const TextStyle(
              fontSize: 11,
              height: 1.4,
              color: AppColors.textPrimary,
            ),
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Kabari aku saat saldo cukup',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  SizedBox(height: 2),
                  Text(
                    'Notifikasi muncul begitu saldomu mencukupi.',
                    style: TextStyle(
                      fontSize: 10,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            Switch(
              value: _remind,
              onChanged: (v) => setState(() => _remind = v),
              activeColor: Colors.white,
              activeTrackColor: AppColors.success,
            ),
          ],
        ),
        const SizedBox(height: 12),
        _FilledBtn(
          label: 'Oke, Nabung Dulu!',
          onTap: () => Navigator.of(context).pop(_remind),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Bagian bersama
// ---------------------------------------------------------------------------

/// 80500 -> "81 rb", 2500000 -> "2,5 jt"
String _compact(int v) {
  if (v >= 1000000) {
    final m = v / 1000000;
    final s = m.toStringAsFixed(m >= 10 ? 0 : 1)
        .replaceAll('.', ',')
        .replaceAll(RegExp(r',0$'), '');
    return '$s jt';
  }
  if (v >= 1000) return '${(v / 1000).round()} rb';
  return '$v';
}

class _PopupShell extends StatelessWidget {
  const _PopupShell({
    required this.icon,
    required this.iconBg,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.children,
  });

  final IconData icon;
  final Color iconBg;
  final Color iconColor;
  final String title;
  final String subtitle;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 340),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(color: iconBg, shape: BoxShape.circle),
                  child: Icon(icon, size: 24, color: iconColor),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                title,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                subtitle,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 11,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 16),
              ...children,
            ],
          ),
        ),
      ),
    );
  }
}

class _ItemCard extends StatelessWidget {
  const _ItemCard({required this.item});

  final Wishlist item;

  @override
  Widget build(BuildContext context) {
    final initial = item.name.isEmpty ? '?' : item.name[0].toUpperCase();

    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppColors.fieldFill,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: [
          Container(
            width: 28,
            height: 28,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
              color: AppColors.primary,
              shape: BoxShape.circle,
            ),
            child: Text(
              initial,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                color: Colors.white,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
                Text(
                  'Harga ${Formatter.rupiah(item.targetAmount, dot: true)}',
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
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
          ),
        ),
        Text(
          value,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w800,
            color: AppColors.textPrimary,
          ),
        ),
      ],
    );
  }
}

class _FilledBtn extends StatelessWidget {
  const _FilledBtn({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 46,
      child: ElevatedButton(
        onPressed: onTap,
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          elevation: 0,
          shape: const StadiumBorder(),
        ),
        child: Text(
          label,
          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
        ),
      ),
    );
  }
}

class _OutlineBtn extends StatelessWidget {
  const _OutlineBtn({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 46,
      child: OutlinedButton(
        onPressed: onTap,
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.textPrimary,
          side: const BorderSide(color: AppColors.inputBorder),
          shape: const StadiumBorder(),
        ),
        child: Text(
          label,
          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
        ),
      ),
    );
  }
}