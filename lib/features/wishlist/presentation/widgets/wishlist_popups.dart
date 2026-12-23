import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/formatter.dart';
import '../../domain/entities/wishlist.dart';

enum EnoughResult { buy, later }

/// Popup 1. true = Masih, false = Tidak, null = ditutup tanpa memilih.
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
/// Tombol "Arahkan ke Link Pembelian" hanya muncul untuk kategori Barang.
Future<EnoughResult?> showBalanceEnoughDialog(
  BuildContext context, {
  required Wishlist item,
  required int balance,
}) {
  final left = balance - item.targetAmount;
  final isGoods = item.category == WishlistCategory.goods;

  return showDialog<EnoughResult>(
    context: context,
    barrierColor: Colors.black54,
    builder: (ctx) => _PopupShell(
      icon: Icons.check,
      iconBg: AppColors.primarySoft,
      iconColor: AppColors.success,
      title: 'Saldo kamu cukup!',
      subtitle: isGoods
          ? 'Wishlist ${item.name} ini bisa langsung terwujud.'
          : 'Barang ini bisa langsung dibeli dari tabunganmu.',
      children: [
        _ItemCard(item: item, showPricePrefix: isGoods),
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
        if (isGoods) ...[
          _FilledBtn(
            label: 'Arahkan ke Link Pembelian',
            onTap: () => Navigator.of(ctx).pop(EnoughResult.buy),
          ),
          const SizedBox(height: 8),
          _OutlineBtn(
            label: 'Nanti dulu',
            onTap: () => Navigator.of(ctx).pop(EnoughResult.later),
          ),
        ] else ...[
          _OutlineBtn(
            label: 'Nanti dulu',
            onTap: () => Navigator.of(ctx).pop(EnoughResult.later),
          ),
        ],
      ],
    ),
  );
}

/// Popup 3: saldo belum cukup.
/// Mengembalikan nilai toggle "Kabari aku saat saldo cukup" kalau menekan tombol,
/// atau null kalau ditutup tanpa memilih.
Future<bool?> showBalanceNotEnoughDialog(
  BuildContext context, {
  required Wishlist item,
  required int balance,
  required int suggestionDays,
  bool initialRemind = true,
  VoidCallback? onCancelWishlist,
}) {
  return showDialog<bool>(
    context: context,
    barrierColor: Colors.black54,
    builder: (_) => BalanceNotEnoughDialogView(
      item: item,
      balance: balance,
      suggestionDays: suggestionDays,
      initialRemind: initialRemind,
      onCancelWishlist: onCancelWishlist,
    ),
  );
}

class BalanceNotEnoughDialogView extends StatefulWidget {
  const BalanceNotEnoughDialogView({
    super.key,
    required this.item,
    required this.balance,
    required this.suggestionDays,
    this.initialRemind = true,
    this.onCancelWishlist,
  });

  final Wishlist item;
  final int balance;
  final int suggestionDays;
  final bool initialRemind;
  final VoidCallback? onCancelWishlist;

  @override
  State<BalanceNotEnoughDialogView> createState() =>
      _BalanceNotEnoughDialogViewState();
}

class _BalanceNotEnoughDialogViewState
    extends State<BalanceNotEnoughDialogView> {
  late bool _remind = widget.initialRemind;

  @override
  Widget build(BuildContext context) {
    final target = widget.item.targetAmount;
    final shortfall = (target - widget.balance).clamp(0, target).toInt();
    final progress =
        target <= 0 ? 0.0 : (widget.balance / target).clamp(0.0, 1.0);
    final percent = (progress * 100).floor();
    final days = widget.suggestionDays <= 0 ? 1 : widget.suggestionDays;
    final perDay = (shortfall / days).ceil();

    return _PopupShell(
      icon: Icons.monetization_on_outlined,
      iconBg: AppColors.warningSoft,
      iconColor: AppColors.warning,
      title: 'Saldo belum cukup',
      subtitle: 'Saldo di tabungan belum cukup untuk mewujudkan wishlistmu ini',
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
                  minHeight: 7,
                  backgroundColor: AppColors.primarySoft,
                  valueColor: const AlwaysStoppedAnimation(AppColors.primary),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Text(
              '$percent%',
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: AppColors.primary,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Flexible(
              child: Text(
                'Saldo ${Formatter.rupiah(widget.balance, dot: true)}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 11,
                  color: AppColors.textSecondary,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                'Kurang ${Formatter.rupiah(shortfall, dot: true)}',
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
        const SizedBox(height: 12),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: AppColors.primarySoft.withValues(alpha: 0.45),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Text(
            'Saran : sisihkan sekitar ${Formatter.rupiah(perDay, dot: true)} '
            'per hari selama $days hari.',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 11,
              height: 1.45,
              color: AppColors.textPrimary,
            ),
          ),
        ),
        const SizedBox(height: 14),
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
                      fontWeight: FontWeight.w700,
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
            const SizedBox(width: 8),
            Switch(
              value: _remind,
              onChanged: (v) => setState(() => _remind = v),
              thumbColor: const WidgetStatePropertyAll(Colors.white),
              trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
              trackColor: WidgetStateProperty.resolveWith(
                (states) => states.contains(WidgetState.selected)
                    ? AppColors.primary
                    : AppColors.inputBorder,
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        _FilledBtn(
          label: 'Masukkan wishlist pada tabungan',
          onTap: () => Navigator.of(context).pop(_remind),
        ),
        const SizedBox(height: 8),
        _OutlineBtn(
          label: 'Batal diwujudkan',
          onTap: () {
            widget.onCancelWishlist?.call();
            Navigator.of(context).pop(false);
          },
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Bagian bersama
// ---------------------------------------------------------------------------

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
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 340),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(color: iconBg, shape: BoxShape.circle),
                  child: Icon(icon, size: 22, color: iconColor),
                ),
              ),
              const SizedBox(height: 14),
              Text(
                title,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                subtitle,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 11,
                  height: 1.4,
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
  const _ItemCard({
    required this.item,
    this.showPricePrefix = false,
  });

  final Wishlist item;
  final bool showPricePrefix;

  @override
  Widget build(BuildContext context) {
    final initial = item.name.trim().isEmpty
        ? '?'
        : item.name.trim()[0].toUpperCase();
    final priceText = Formatter.rupiah(item.targetAmount, dot: true);

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.primarySoft.withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppColors.primarySoft,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              initial,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: AppColors.primary,
              ),
            ),
          ),
          const SizedBox(width: 12),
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
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  showPricePrefix ? 'Harga $priceText' : priceText,
                  style: const TextStyle(
                    fontSize: 11,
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
            fontWeight: FontWeight.w700,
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
      height: 44,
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
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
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
      height: 44,
      child: OutlinedButton(
        onPressed: onTap,
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.textSecondary,
          side: const BorderSide(color: AppColors.inputBorder),
          shape: const StadiumBorder(),
        ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
        ),
      ),
    );
  }
}