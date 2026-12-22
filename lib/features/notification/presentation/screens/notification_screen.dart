import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/formatter.dart';
import '../../../../shared/widgets/circle_back_button.dart';
import '../../domain/entities/app_notification.dart';
import '../controllers/notification_controller.dart';
import '../widgets/notification_kind_style.dart';

enum _Group { today, yesterday, thisWeek, older }

extension _GroupLabel on _Group {
  String get label {
    switch (this) {
      case _Group.today:
        return 'HARI INI';
      case _Group.yesterday:
        return 'KEMARIN';
      case _Group.thisWeek:
        return 'MINGGU INI';
      case _Group.older:
        return 'LEBIH LAMA';
    }
  }
}

_Group _groupOf(DateTime t, DateTime now) {
  final today = DateTime(now.year, now.month, now.day);
  final day = DateTime(t.year, t.month, t.day);
  final diff = today.difference(day).inDays;

  if (diff <= 0) return _Group.today;
  if (diff == 1) return _Group.yesterday;
  if (diff < 7) return _Group.thisWeek;
  return _Group.older;
}

List<MapEntry<_Group, List<AppNotification>>> _groupByDate(
  List<AppNotification> items,
) {
  final now = DateTime.now();
  final map = <_Group, List<AppNotification>>{};
  for (final n in items) {
    map.putIfAbsent(_groupOf(n.createdAt, now), () => []).add(n);
  }
  return [
    for (final g in _Group.values)
      if (map.containsKey(g)) MapEntry(g, map[g]!),
  ];
}

class NotificationScreen extends GetView<NotificationController> {
  const NotificationScreen({super.key});

  static const double _maxWidth = 480;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [AppColors.mint, Colors.white],
            stops: [0, 0.4],
          ),
        ),
        child: SafeArea(
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: _maxWidth),
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                    child: _Header(controller: controller),
                  ),
                  const SizedBox(height: 14),
                  _FilterChips(controller: controller),
                  const SizedBox(height: 8),
                  Expanded(child: _NotificationList(controller: controller)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.controller});

  final NotificationController controller;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const CircleBackButton(),
        const SizedBox(width: 12),
        const Expanded(
          child: Text(
            'Notifikasi',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Obx(
          () => FilledButton(
            onPressed: controller.hasUnread ? controller.markAllAsRead : null,
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              disabledBackgroundColor: AppColors.inputBorder,
              disabledForegroundColor: AppColors.textSecondary,
              shape: const StadiumBorder(),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: const Text(
              'Tandai semua dibaca',
              style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
            ),
          ),
        ),
      ],
    );
  }
}

class _FilterChips extends StatelessWidget {
  const _FilterChips({required this.controller});

  final NotificationController controller;

  static const _chipFilters = <NotificationFilter>[
    NotificationFilter.all,
    NotificationFilter.unread,
    NotificationFilter.delay,
    NotificationFilter.balance,
    NotificationFilter.transaction,
  ];

  static const _labels = <NotificationFilter, String>{
    NotificationFilter.all: 'Semua',
    NotificationFilter.unread: 'Belum dibaca',
    NotificationFilter.delay: 'Masa Tunda',
    NotificationFilter.balance: 'Saldo',
    NotificationFilter.transaction: 'Transaksi',
  };

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final selected = controller.filter.value;
      final unread = controller.unreadCount;

      return SizedBox(
        height: 34,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          itemCount: _chipFilters.length,
          separatorBuilder: (_, __) => const SizedBox(width: 8),
          itemBuilder: (_, i) {
            final f = _chipFilters[i];
            final isSelected = f == selected;
            final count = (f == NotificationFilter.unread && unread > 0)
                ? ' ($unread)'
                : '';

            return InkWell(
              onTap: () => controller.setFilter(f),
              borderRadius: BorderRadius.circular(20),
              child: Container(
                alignment: Alignment.center,
                padding: const EdgeInsets.symmetric(horizontal: 14),
                decoration: BoxDecoration(
                  color: isSelected ? AppColors.primary : Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: isSelected
                        ? AppColors.primary
                        : AppColors.inputBorder,
                  ),
                ),
                child: Text(
                  '${_labels[f]}$count',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: isSelected ? Colors.white : AppColors.textPrimary,
                  ),
                ),
              ),
            );
          },
        ),
      );
    });
  }
}

class _NotificationList extends StatelessWidget {
  const _NotificationList({required this.controller});

  final NotificationController controller;

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final items = controller.filtered;

      if (controller.isLoading.value && controller.notifications.isEmpty) {
        return const Center(
          child: CircularProgressIndicator(color: AppColors.primary),
        );
      }

      if (items.isEmpty) {
        return RefreshIndicator(
          color: AppColors.primary,
          onRefresh: controller.load,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            children: const [
              SizedBox(height: 120),
              Icon(
                Icons.notifications_off_outlined,
                size: 40,
                color: AppColors.textSecondary,
              ),
              SizedBox(height: 12),
              Text(
                'Tidak ada notifikasi.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
              ),
            ],
          ),
        );
      }

      final groups = _groupByDate(items);

      return RefreshIndicator(
        color: AppColors.primary,
        onRefresh: controller.load,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: [
            for (final entry in groups) ...[
              Padding(
                padding: const EdgeInsets.only(top: 8, bottom: 8),
                child: Text(
                  entry.key.label,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.6,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
              for (final item in entry.value)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: _NotificationCard(
                    item: item,
                    onTap: () => controller.open(item),
                    onDelete: () => controller.remove(item.id),
                  ),
                ),
            ],
          ],
        ),
      );
    });
  }
}

class _NotificationCard extends StatelessWidget {
  const _NotificationCard({
    required this.item,
    required this.onTap,
    required this.onDelete,
  });

  final AppNotification item;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final style = item.kind.style;

    return Material(
      color: item.isRead ? Colors.white : const Color(0xFFEEF5F0),
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(
          color: item.isRead ? AppColors.inputBorder : Colors.transparent,
        ),
      ),
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 8, 12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: style.bg,
                  shape: BoxShape.circle,
                ),
                child: Icon(style.icon, size: 18, color: style.fg),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            item.title,
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          Formatter.notificationTime(item.createdAt),
                          style: const TextStyle(
                            fontSize: 10,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        if (!item.isRead) ...[
                          const SizedBox(width: 4),
                          Container(
                            width: 6,
                            height: 6,
                            decoration: const BoxDecoration(
                              color: AppColors.success,
                              shape: BoxShape.circle,
                            ),
                          ),
                        ],
                        const SizedBox(width: 2),
                        InkWell(
                          onTap: onDelete,
                          customBorder: const CircleBorder(),
                          child: const Padding(
                            padding: EdgeInsets.all(4),
                            child: Icon(
                              Icons.close,
                              size: 16,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Padding(
                      padding: const EdgeInsets.only(right: 4),
                      child: Text(
                        item.message,
                        style: const TextStyle(
                          fontSize: 12,
                          height: 1.4,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}