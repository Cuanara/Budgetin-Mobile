import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../../../../core/config/api_endpoint.dart';
import '../../domain/entities/app_notification.dart';

abstract class NotificationRemoteDataSource {
  Future<List<AppNotification>> getNotifications();
  Future<void> markAsRead(String id);
  Future<void> markAllAsRead();
  Future<void> deleteNotification(String id);
  Future<void> registerDeviceToken({
    required String token,
    required String platform,
  }) async {}
}

class NotificationRemoteDataSourceImpl implements NotificationRemoteDataSource {
  NotificationRemoteDataSourceImpl(
    this._dio, {
    NotificationRemoteDataSource? fallback,
  }) : _fallback = fallback ?? NotificationMockDataSource();

  final Dio _dio;
  final NotificationRemoteDataSource _fallback;

  @override
  Future<List<AppNotification>> getNotifications() async {
    try {
      final response = await _dio.get<dynamic>(ApiEndpoint.notifications);
      return _parseNotifications(response.data);
    } catch (e) {
      debugPrint('⚠️ [Notification] GET /notifications fallback ke mock: $e');
      return _fallback.getNotifications();
    }
  }

  @override
  Future<void> markAsRead(String id) async {
    try {
      await _dio.patch<dynamic>('/notifications/$id/read');
    } catch (e) {
      debugPrint('⚠️ [Notification] PATCH read fallback ke mock: $e');
      await _fallback.markAsRead(id);
    }
  }

  @override
  Future<void> markAllAsRead() async {
    try {
      await _dio.patch<dynamic>('/notifications/read-all');
    } catch (e) {
      debugPrint('⚠️ [Notification] PATCH read-all fallback ke mock: $e');
      await _fallback.markAllAsRead();
    }
  }

  @override
  Future<void> deleteNotification(String id) async {
    try {
      await _dio.delete<dynamic>('/notifications/$id');
    } catch (e) {
      debugPrint('⚠️ [Notification] DELETE fallback ke mock: $e');
      await _fallback.deleteNotification(id);
    }
  }

  @override
  Future<void> registerDeviceToken({
    required String token,
    required String platform,
  }) async {
    try {
      await _dio.post<dynamic>(
        '/users/token-device',
        data: {'token': token, 'platform': platform},
      );
    } catch (e) {
      debugPrint('⚠️ [Notification] POST /users/token-device gagal: $e');
    }
  }

  List<AppNotification> _parseNotifications(dynamic raw) {
    dynamic listData = raw;
    if (raw is Map) {
      listData = raw['data'] ?? raw['notifications'] ?? raw['items'] ?? [];
    }
    if (listData is Map) {
      listData = listData['data'] ?? listData['items'] ?? [];
    }
    if (listData is! List) return const [];

    return [
      for (final item in listData)
        if (item is Map) _fromMap(Map<String, dynamic>.from(item)),
    ];
  }

  AppNotification _fromMap(Map<String, dynamic> raw) {
    final nested = raw['data'] is Map
        ? Map<String, dynamic>.from(raw['data'] as Map)
        : <String, dynamic>{};
    final map = <String, dynamic>{...nested, ...raw};

    final kind = _parseKind(map['kind'] ?? map['type']);
    final wishlistId =
        map['wishlist_id']?.toString() ?? map['wishlistId']?.toString();

    final createdRaw = map['created_at'] ?? map['createdAt'];
    final createdAt = createdRaw != null
        ? (_parseUtc(createdRaw.toString())?.toLocal() ?? DateTime.now())
        : DateTime.now();

    final isRead =
        map['is_read'] == true ||
        map['isRead'] == true ||
        map['read_at'] != null;

    final title = _normalizeTitle(kind, map['title']?.toString());
    final message = _normalizeMessage(
      kind,
      map['message']?.toString() ?? map['body']?.toString(),
      map,
    );

    return AppNotification(
      id: (map['id'] ?? '').toString(),
      kind: kind,
      title: title,
      message: message,
      createdAt: createdAt,
      isRead: isRead,
      wishlistId: wishlistId,
    );
  }

  DateTime? _parseUtc(String s) {
    final hasZone = s.endsWith('Z') || RegExp(r'[+-]\d{2}:?\d{2}$').hasMatch(s);
    final normalized = s.contains(' ') ? s.replaceFirst(' ', 'T') : s;
    return DateTime.tryParse(hasZone ? normalized : '${normalized}Z');
  }

  NotificationKind _parseKind(Object? rawKind) {
    final value = (rawKind ?? '').toString().toLowerCase().trim();
    switch (value) {
      case 'wishlist_delay_started':
      case 'delay_started':
      case 'delaystarted':
        return NotificationKind.delayStarted;

      case 'wishlist_delay_ended':
      case 'delay_ended':
      case 'delayended':
        return NotificationKind.delayEnded;

      case 'wishlist_delay_reminder':
      case 'day_before_reminder':
      case 'daybeforereminder':
      case 'delay_reminder':
        return NotificationKind.dayBeforeReminder;

      case 'wishlist_balance_sufficient':
      case 'balance_enough':
      case 'balanceenough':
        return NotificationKind.balanceEnough;

      case 'transaction_succeed':
      case 'transaction_success':
      case 'transactionsuccess':
        return NotificationKind.transactionSuccess;

      case 'budget_almost_depleted':
      case 'budget_warning':
      case 'budgetwarning':
        return NotificationKind.budgetWarning;

      case 'budget_rollover':
      case 'budgetrollover':
      case 'end_of_month_budget':
      case 'budget_remaining':
      case 'budget_rollover_reminder':
        return NotificationKind.budgetRollover;

      default:
        debugPrint('⚠️ [Notification] type tidak dikenal: "$value"');
        return NotificationKind.transactionSuccess;
    }
  }

  String _normalizeTitle(NotificationKind kind, String? rawTitle) {
    switch (kind) {
      case NotificationKind.delayStarted:
        return 'Masa Tunda Dimulai';
      case NotificationKind.delayEnded:
        return 'Masa Tunda Berakhir';
      case NotificationKind.dayBeforeReminder:
        return 'Pengingat Masa Tunda';
      case NotificationKind.balanceEnough:
        return 'Saldo Sudah Cukup';
      case NotificationKind.transactionSuccess:
        return 'Transaksi Berhasil';
      case NotificationKind.budgetWarning:
        return 'Budget Hampir Habis';
      case NotificationKind.budgetRollover:
        return 'Budget Bulanan Masih Tersisa';
    }
  }

  String _normalizeMessage(
    NotificationKind kind,
    String? rawMessage,
    Map<String, dynamic> map,
  ) {
    final cleaned = rawMessage?.trim();
    if (cleaned != null && cleaned.isNotEmpty) {
      return cleaned;
    }

    final itemName =
        (map['wishlist_name'] ??
                map['item_name'] ??
                map['title_item'] ??
                'Item Wishlist')
            .toString();

    switch (kind) {
      case NotificationKind.delayStarted:
        return '“$itemName” masuk wishlist dengan masa tunda. Kami ingatkan lagi setelah masa tunda habis.';
      case NotificationKind.delayEnded:
        return 'Masa tunda untuk “$itemName” sudah habis nih, kira kira kamu jadi tetap mau beli ga nih?';
      case NotificationKind.dayBeforeReminder:
        return 'Masa tunda buat check out “$itemName” sisa 1 hari lagi nih. Masih ada waktu buat mikir lagi.';
      case NotificationKind.balanceEnough:
        return 'Saldo kamu udah cukup nih buat checkout “$itemName”. Checkout sekarang!';
      case NotificationKind.transactionSuccess:
        return 'Transaksi kamu sudah tercatat dan saldo budget sudah diperbarui.';
      case NotificationKind.budgetWarning:
        return 'Pengeluaran kategori Makan sudah 80% dari budget bulan ini. Yuk, lebih hemat di sisa bulan ini.';
      case NotificationKind.budgetRollover:
        return 'Budget bulananmu bulan ini masih tersisa. Segera alokasikan sisa budgetmu.';
    }
  }
}

/// Data contoh dengan teks seragam dan notifikasi sisa budget akhir bulan.
class NotificationMockDataSource implements NotificationRemoteDataSource {
  List<AppNotification> _items = _seed();

  static List<AppNotification> _seed() {
    final now = DateTime.now();
    DateTime at(int daysAgo, int hour, int minute) {
      final d = now.subtract(Duration(days: daysAgo));
      return DateTime(d.year, d.month, d.day, hour, minute);
    }

    return [
      AppNotification(
        id: '1',
        kind: NotificationKind.delayEnded,
        title: 'Masa Tunda Berakhir',
        message: 'Masa tunda untuk “Headphone Nirkabel” sudah habis nih, kira kira kamu jadi tetap mau beli ga nih?',
        createdAt: at(0, 10, 24),
      ),
      AppNotification(
        id: '2',
        kind: NotificationKind.balanceEnough,
        title: 'Saldo Sudah Cukup',
        message: 'Saldo kamu udah cukup nih buat checkout “Sepatu Lari”. Checkout sekarang!',
        createdAt: at(1, 18, 0),
      ),
      AppNotification(
        id: '3',
        kind: NotificationKind.dayBeforeReminder,
        title: 'Pengingat Masa Tunda',
        message: 'Masa tunda buat check out “Tas Ransel” sisa 1 hari lagi nih. Masih ada waktu buat mikir lagi.',
        createdAt: at(1, 9, 0),
        isRead: true,
      ),
      AppNotification(
        id: '4',
        kind: NotificationKind.transactionSuccess,
        title: 'Transaksi Berhasil',
        message: 'Pemasukan Rp 100.000 ( Bonus Januari ) sudah ditambahkan ke Budget bulanan. Saldo budget bulanan sudah diperbarui.',
        createdAt: at(2, 8, 30),
        isRead: true,
      ),
      AppNotification(
        id: '5',
        kind: NotificationKind.budgetWarning,
        title: 'Budget Makan Hampir Habis',
        message: 'Pengeluaran kategori Makan sudah 80% dari budget bulan ini. Yuk, lebih hemat di sisa bulan ini.',
        createdAt: at(3, 19, 15),
        isRead: true,
      ),
      AppNotification(
        id: '6',
        kind: NotificationKind.budgetRollover,
        title: 'Budget Bulanan Masih Tersisa',
        message: 'Budget bulananmu akhir bulan ini masih tersisa. Segera alokasikan sisa budgetmu.',
        createdAt: at(4, 12, 0),
        isRead: false,
      ),
      AppNotification(
        id: '7',
        kind: NotificationKind.transactionSuccess,
        title: 'Transaksi Berhasil',
        message: 'Pengeluaran Rp 15.000 ( Beli Boba ) sudah dicatat ke kategori Jajan.',
        createdAt: at(5, 16, 40),
        isRead: true,
      ),
      AppNotification(
        id: '8',
        kind: NotificationKind.delayStarted,
        title: 'Masa Tunda Dimulai',
        message: '“Tas Ransel” masuk wishlist dengan masa tunda 7 hari. Kami ingatkan lagi setelah masa tunda habis.',
        createdAt: at(8, 13, 5),
        isRead: true,
      ),
    ];
  }

  @override
  Future<List<AppNotification>> getNotifications() async {
    await Future<void>.delayed(const Duration(milliseconds: 300));
    return List.of(_items);
  }

  @override
  Future<void> markAsRead(String id) async {
    await Future<void>.delayed(const Duration(milliseconds: 100));
    _items = [
      for (final n in _items) n.id == id ? n.copyWith(isRead: true) : n,
    ];
  }

  @override
  Future<void> markAllAsRead() async {
    await Future<void>.delayed(const Duration(milliseconds: 100));
    _items = [for (final n in _items) n.copyWith(isRead: true)];
  }

  @override
  Future<void> deleteNotification(String id) async {
    await Future<void>.delayed(const Duration(milliseconds: 100));
    _items = _items.where((n) => n.id != id).toList();
  }

  @override
  Future<void> registerDeviceToken({
    required String token,
    required String platform,
  }) async {}
}
