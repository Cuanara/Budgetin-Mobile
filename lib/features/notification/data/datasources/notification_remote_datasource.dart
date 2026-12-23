import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../../../../core/config/api_endpoint.dart';
import '../../../../core/network/dio_error_mapper.dart';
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
  NotificationRemoteDataSourceImpl(this._dio);

  final Dio _dio;

  // Tidak ada data contoh: kegagalan server diteruskan ke repository.
  @override
  Future<List<AppNotification>> getNotifications() async {
    try {
      final response = await _dio.get<dynamic>(ApiEndpoint.notifications);
      return _parseNotifications(response.data);
    } on DioException catch (e) {
      debugPrint(
        '❌ [Notification] GET gagal: ${e.response?.statusCode} ${e.message}',
      );
      throw mapDioException(e);
    }
  }

  @override
  Future<void> markAsRead(String id) async {
    try {
      await _dio.patch<dynamic>('/notifications/$id/read');
    } on DioException catch (e) {
      debugPrint(
        '❌ [Notification] PATCH read gagal: ${e.response?.statusCode} ${e.message}',
      );
      throw mapDioException(e);
    }
  }

  @override
  Future<void> markAllAsRead() async {
    try {
      await _dio.patch<dynamic>('/notifications/read-all');
    } on DioException catch (e) {
      debugPrint(
        '❌ [Notification] PATCH read-all gagal: ${e.response?.statusCode} ${e.message}',
      );
      throw mapDioException(e);
    }
  }

  @override
  Future<void> deleteNotification(String id) async {
    // Tanpa fallback mock: kegagalan harus sampai ke layar.
    try {
      await _dio.delete<dynamic>(ApiEndpoint.notificationById(id));
    } on DioException catch (e) {
      debugPrint(
        '❌ [Notification] DELETE gagal: ${e.response?.statusCode} ${e.message}',
      );
      throw mapDioException(e);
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

    final title = _normalizeTitle(kind, map);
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

  /// Nama kategori dari server, kalau ada.
  String? _categoryName(Map<String, dynamic> map) {
    final category = map['category'];
    final name =
        (map['category_name'] ??
                (category is Map ? category['name'] : category))
            ?.toString()
            .trim();
    return name == null || name.isEmpty ? null : name;
  }

  String _normalizeTitle(NotificationKind kind, Map<String, dynamic> map) {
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
        final category = _categoryName(map);
        if (category != null) return 'Budget $category Hampir Habis';
        // Judul server dipakai karena bisa sudah memuat nama kategori.
        final rawTitle = map['title']?.toString().trim() ?? '';
        return rawTitle.isEmpty ? 'Budget Hampir Habis' : rawTitle;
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
        final category = _categoryName(map);
        final label = category == null ? '' : ' kategori $category';
        return 'Pengeluaran$label sudah mendekati batas budget bulan ini. Yuk, lebih hemat di sisa bulan ini.';
      case NotificationKind.budgetRollover:
        return 'Budget bulananmu bulan ini masih tersisa. Segera alokasikan sisa budgetmu.';
    }
  }
}