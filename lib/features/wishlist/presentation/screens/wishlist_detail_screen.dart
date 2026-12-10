import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/formatter.dart';
import '../../../../shared/navigation/bottom_nav_router.dart';
import '../../../../shared/widgets/app_bottom_nav.dart';
import '../../../../shared/widgets/brand_logo.dart';
import '../../../notification/presentation/widgets/notification_bell.dart';
import '../../../profile/presentation/widgets/account_menu_button.dart';
import '../../domain/entities/wishlist.dart';
import '../controllers/wishlist_controller.dart';
import '../widgets/wishlist_actions.dart';

class WishlistDetailScreen extends StatefulWidget {
  const WishlistDetailScreen({super.key});

  @override
  State<WishlistDetailScreen> createState() => _WishlistDetailScreenState();
}

class _WishlistDetailScreenState extends State<WishlistDetailScreen> {
  static const double _maxWidth = 480;

  final WishlistController _controller = Get.find<WishlistController>();
  late final WishlistActions _actions = WishlistActions(_controller);
  late final String _id;

  Wishlist? _last;

  @override
  void initState() {
    super.initState();

    final args = Get.arguments;

    _id = args is Map
        ? (args['wishlistId']?.toString() ?? '')
        : '${args ?? ''}';

    _last = _controller.byId(_id);
  }

  Future<void> _archive(Wishlist item) async {
    final success = await _actions.archive(context, item);

    if (!success || !mounted) return;

    Get.back<dynamic>(result: 'archived');
  }

  Future<void> _delete(Wishlist item) async {
    final success = await _actions.delete(
      context,
      id: item.id,
      name: item.name,
      price: item.targetAmount,
    );

    if (success && mounted) {
      Get.back<dynamic>();
    }
  }

  Future<void> _restore(Wishlist item) async {
    final success = await _actions.restore(
      id: item.id,
      name: item.name,
    );

    if (!success || !mounted) return;

    Get.back<dynamic>(result: 'restored');
  }

  Future<void> _moveToSavings(Wishlist item) async {
    final success = await _actions.moveToSavings(item);

    if (!success || !mounted) return;

    // Memastikan area tombol langsung diperbarui setelah berhasil.
    setState(() {});
  }

  Widget _buildHeader() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Row(
          children: [
            Expanded(
              child: Align(
                alignment: Alignment.centerLeft,
                child: BrandLogo(),
              ),
            ),
            NotificationBell(size: 40),
            SizedBox(width: 8),
            AccountMenuButton(size: 40),
          ],
        ),
        const SizedBox(height: 14),
        Text(
          Formatter.longDate(DateTime.now()),
          style: const TextStyle(
            fontSize: 11,
            color: AppColors.textSecondary,
          ),
        ),
        const SizedBox(height: 4),
        const Row(
          children: [
            Icon(
              Icons.favorite_border,
              size: 22,
              color: AppColors.textPrimary,
            ),
            SizedBox(width: 6),
            Text(
              'Detail Wishlist',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildBackAndArchiveRow(Wishlist item) {
    final isArchived = item.status == WishlistStatus.archived;

    return Row(
      children: [
        InkWell(
          onTap: () => Get.back<dynamic>(),
          borderRadius: BorderRadius.circular(12),
          child: const Padding(
            padding: EdgeInsets.symmetric(vertical: 4),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.chevron_left_rounded,
                  size: 20,
                  color: AppColors.primary,
                ),
                SizedBox(width: 2),
                Text(
                  'Wishlist',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: AppColors.primary,
                  ),
                ),
              ],
            ),
          ),
        ),
        if (!isArchived) ...[
          const Spacer(),
          SizedBox(
            height: 34,
            child: ElevatedButton(
              onPressed: () => _archive(item),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                elevation: 0,
                padding: const EdgeInsets.symmetric(horizontal: 14),
                shape: const StadiumBorder(),
              ),
              child: const Text(
                'Arsipkan Wishlist Ini',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildLinkButton(
    Wishlist item, {
    required bool enabled,
  }) {
    final hasLink = item.link?.trim().isNotEmpty == true;
    final canOpen = enabled && hasLink;
    const disabledColor = Color(0xFF898989);

    return SizedBox(
      width: double.infinity,
      height: 40,
      child: ElevatedButton(
        onPressed: canOpen
            ? () async {
                await _actions.openLink(item);
              }
            : null,
        style: ElevatedButton.styleFrom(
          backgroundColor: canOpen ? AppColors.primary : disabledColor,
          foregroundColor: Colors.white,
          disabledBackgroundColor: disabledColor,
          disabledForegroundColor: Colors.white,
          elevation: 0,
          shape: const StadiumBorder(),
        ),
        child: const Text(
          'Arahkan Ke Link Pembelian',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }

  Widget _buildFilledButton({
    required String label,
    required VoidCallback onPressed,
  }) {
    return SizedBox(
      width: double.infinity,
      height: 50,
      child: ElevatedButton(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          elevation: 0,
          shape: const StadiumBorder(),
          padding: const EdgeInsets.symmetric(horizontal: 12),
        ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }

  Widget _buildOutlinedButton({
    required String label,
    required VoidCallback onPressed,
  }) {
    return SizedBox(
      width: double.infinity,
      height: 40,
      child: OutlinedButton(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.primary,
          side: const BorderSide(color: AppColors.primary),
          shape: const StadiumBorder(),
          padding: const EdgeInsets.symmetric(horizontal: 12),
        ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }

  /// Tombol berubah berdasarkan jenis barang, masa tunda, dan kecukupan saldo.
  Widget _buildActionArea(
    Wishlist item, {
    required int savingsBalance,
  }) {
    if (item.status == WishlistStatus.archived) {
      return _buildFilledButton(
        label: 'Kembali ke Wishlist',
        onPressed: () => _restore(item),
      );
    }

    final isGoods = item.category == WishlistCategory.goods;
    final delayFinished = item.isDelayOver;
    final isEnough = savingsBalance >= item.targetAmount;
    final alreadyAddedToSavings =
        _controller.hasBeenAddedToSavings(item.id);

    // Masa tunda belum selesai:
    // Barang menampilkan link abu-abu; Bukan Barang tidak menampilkan tombol.
    if (!delayFinished) {
      if (!isGoods) return const SizedBox.shrink();

      return _buildLinkButton(
        item,
        enabled: false,
      );
    }

    // Masa tunda selesai, tetapi saldo belum cukup.
    if (!isEnough) {
      final addButton = alreadyAddedToSavings
          ? null
          : _buildFilledButton(
              label: 'Tambahkan Wishlist Pada Tabungan',
              onPressed: () => _moveToSavings(item),
            );

      // Bukan Barang hanya menampilkan tombol tambah ke Tabungan.
      if (!isGoods) {
        return addButton ?? const SizedBox.shrink();
      }

      // Barang menampilkan link abu-abu dan tombol tambah ke Tabungan.
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildLinkButton(
            item,
            enabled: false,
          ),
          if (addButton != null) ...[
            const SizedBox(height: 8),
            addButton,
          ],
        ],
      );
    }

    // Masa tunda selesai dan saldo cukup.
    if (!isGoods) {
      return _buildFilledButton(
        label: 'Sudah Mewujudkan Wishlist Ini!',
        onPressed: () => _archive(item),
      );
    }

    // Untuk Barang: link aktif dan tombol sudah mewujudkan.
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildLinkButton(
          item,
          enabled: true,
        ),
        const SizedBox(height: 8),
        _buildOutlinedButton(
          label: 'Sudah Mewujudkan Wishlist Ini!',
          onPressed: () => _archive(item),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      bottomNavigationBar: AppBottomNav(
        currentIndex: 1,
        onTap: (index) {
          if (index == 1) {
            Get.back<dynamic>();
          } else {
            goToTab(index, current: 1);
          }
        },
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              AppColors.mint,
              Colors.white,
            ],
            stops: [0, 0.4],
          ),
        ),
        child: SafeArea(
          bottom: false,
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: _maxWidth),
              child: Obx(() {
                final found = _controller.byId(_id);

                if (found != null) {
                  _last = found;
                }

                final item = _last;
                final savingsBalance = _controller.savingsBalance.value;

                return ListView(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                  children: [
                    _buildHeader(),
                    const SizedBox(height: 14),
                    if (item == null)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 48),
                        child: Text(
                          'Wishlist tidak ditemukan.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 13,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      )
                    else ...[
                      _buildBackAndArchiveRow(item),
                      const SizedBox(height: 10),
                      _WishlistOverviewCard(item: item),
                      const SizedBox(height: 10),
                      _DelayInfoCard(item: item),
                      const SizedBox(height: 10),
                      _BalanceCheckCard(
                        item: item,
                        savingsBalance: savingsBalance,
                      ),
                      const SizedBox(height: 12),
                      _buildActionArea(
                        item,
                        savingsBalance: savingsBalance,
                      ),
                    ],
                  ],
                );
              }),
            ),
          ),
        ),
      ),
    );
  }
}

class _WishlistOverviewCard extends StatelessWidget {
  const _WishlistOverviewCard({
    required this.item,
  });

  final Wishlist item;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: _detailCardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            item.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            'Ditambahkan ${Formatter.shortDate(item.createdAt)}',
            style: const TextStyle(
              fontSize: 12,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 7),
          Text(
            Formatter.rupiah(item.targetAmount, dot: true),
            style: const TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w800,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                child: _DetailProgressBar(value: item.progress),
              ),
              const SizedBox(width: 8),
              Text(
                '${item.percent}%',
                style: const TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'Saldo Tabungan: '
            '${Formatter.rupiah(item.savedAmount, dot: true)}',
            style: const TextStyle(
              fontSize: 10,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

class _DelayInfoCard extends StatelessWidget {
  const _DelayInfoCard({
    required this.item,
  });

  final Wishlist item;

  @override
  Widget build(BuildContext context) {
    final segmentCount = item.delayDays <= 0
        ? 1
        : item.delayDays.clamp(1, 14).toInt();

    final totalSeconds = Duration(
      days: item.delayDays <= 0 ? 1 : item.delayDays,
    ).inSeconds;

    final elapsedSeconds =
        DateTime.now().difference(item.createdAt).inSeconds;

    final double progress;

    if (item.isDelayOver || item.delayDays <= 0) {
      progress = 1;
    } else {
      progress = (elapsedSeconds / totalSeconds)
          .clamp(0.0, 1.0)
          .toDouble();
    }

    final filledSegments = (progress * segmentCount)
        .floor()
        .clamp(0, segmentCount)
        .toInt();

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: _detailCardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Masa Tunda',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              _StatusPill(
                label: item.isDelayOver
                    ? 'Berakhir'
                    : '${item.delayDays} Hari',
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
              ),
            ],
          ),
          const SizedBox(height: 9),
          Row(
            children: List.generate(segmentCount, (index) {
              final isFilled = index < filledSegments;

              return Expanded(
                child: Container(
                  height: 5,
                  margin: EdgeInsets.only(
                    right: index == segmentCount - 1 ? 0 : 4,
                  ),
                  decoration: BoxDecoration(
                    color: isFilled
                        ? AppColors.primary
                        : const Color(0xFFDDF0E4),
                    borderRadius: BorderRadius.circular(20),
                  ),
                ),
              );
            }),
          ),
          const SizedBox(height: 9),
          if (item.isDelayOver)
            const Text(
              'Masa tunda berakhir. Wishlist siap untuk dipertimbangkan.',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            )
          else
            Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: 'Sisa ${item.remainingDelayDays} hari. ',
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 12,
                    ),
                  ),
                  TextSpan(
                    text:
                        'Berakhir pada ${Formatter.shortDate(item.delayEndsAt)}.',
                    style: const TextStyle(fontSize: 12),
                  ),
                ],
              ),
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.textPrimary,
              ),
            ),
          const SizedBox(height: 3),
          const Text(
            'Masa tunda membantu memastikan barang ini memang kamu '
            'butuhkan, bukan keputusan impulsif.',
            style: TextStyle(
              fontSize: 10,
              height: 1.35,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

class _BalanceCheckCard extends StatelessWidget {
  const _BalanceCheckCard({
    required this.item,
    required this.savingsBalance,
  });

  final Wishlist item;
  final int savingsBalance;

  @override
  Widget build(BuildContext context) {
    final enough = savingsBalance >= item.targetAmount;
    final difference = enough
        ? savingsBalance - item.targetAmount
        : item.targetAmount - savingsBalance;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: _detailCardDecoration(),
      child: Column(
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Cek kecukupan saldo',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              _StatusPill(
                label: enough ? 'Sudah Cukup' : 'Belum cukup',
                backgroundColor: enough
                    ? const Color(0xFFDDF3E6)
                    : const Color(0xFFFFE7E4),
                foregroundColor: enough
                    ? AppColors.primary
                    : const Color(0xFFC74646),
              ),
            ],
          ),
          const SizedBox(height: 10),
          _BalanceRow(
            label: 'Harga barang',
            amount: item.targetAmount,
          ),
          const SizedBox(height: 6),
          _BalanceRow(
            label: 'Dana terkumpul',
            amount: savingsBalance,
          ),
          const SizedBox(height: 6),
          _BalanceRow(
            label: enough ? 'Sisa Saldo' : 'Kekurangan',
            amount: difference,
          ),
        ],
      ),
    );
  }
}

class _BalanceRow extends StatelessWidget {
  const _BalanceRow({
    required this.label,
    required this.amount,
  });

  final String label;
  final int amount;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              color: AppColors.textSecondary,
            ),
          ),
        ),
        Text(
          Formatter.rupiah(amount, dot: true),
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

class _StatusPill extends StatelessWidget {
  const _StatusPill({
    required this.label,
    required this.backgroundColor,
    required this.foregroundColor,
  });

  final String label;
  final Color backgroundColor;
  final Color foregroundColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 8,
        vertical: 4,
      ),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w700,
          color: foregroundColor,
        ),
      ),
    );
  }
}

class _DetailProgressBar extends StatelessWidget {
  const _DetailProgressBar({
    required this.value,
  });

  final double value;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: LinearProgressIndicator(
        value: value.clamp(0.0, 1.0).toDouble(),
        minHeight: 5,
        backgroundColor: const Color(0xFFDDF0E4),
        valueColor: const AlwaysStoppedAnimation<Color>(
          AppColors.primary,
        ),
      ),
    );
  }
}

BoxDecoration _detailCardDecoration() {
  return BoxDecoration(
    color: Colors.white,
    borderRadius: BorderRadius.circular(16),
    boxShadow: const [
      BoxShadow(
        color: Color(0x100A4938),
        blurRadius: 10,
        offset: Offset(0, 3),
      ),
    ],
  );
}