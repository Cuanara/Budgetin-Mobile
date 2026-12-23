import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../../../../core/config/api_endpoint.dart';
import '../../../../core/network/dio_error_mapper.dart';
import '../../../../core/utils/formatter.dart';
import '../models/savings_model.dart';
import 'savings_remote_datasource.dart';

class SavingsRemoteDataSourceImpl implements SavingsRemoteDataSource {
  SavingsRemoteDataSourceImpl(this.dio);

  final Dio dio;

  static const _savingsWalletName = 'tabungan';
  static const _wishlistGoalName = 'wishlist';

  /// GET /api/savings-goals + GET /api/wallets
  @override
  Future<SavingsOverviewModel> getOverview() async {
    try {
      final goalsRes = await dio.get<dynamic>(ApiEndpoint.savingsGoals);
      final goals = SavingsOverviewModel.fromJson(_asMap(goalsRes.data));

      // Saldo tersedia = saldo wallet "Tabungan". Gagal -> 0, halaman tetap tampil.
      var balance = 0;
      try {
        final walletsRes = await dio.get<dynamic>(ApiEndpoint.wallets);
        balance = _savingsWalletBalance(walletsRes.data);
      } on DioException catch (e) {
        debugPrint('⚠️ [Savings] gagal memuat wallet: ${e.message}');
      }

      return SavingsOverviewModel(
        balance: balance,
        targets: [for (final t in goals.targets) _flagWishlist(t)],
      );
    } on DioException catch (e) {
      throw mapDioException(e);
    }
  }

  /// POST /api/savings-goals. Mengembalikan id target baru.
  @override
  Future<String> addTarget(
    String name,
    int? target, {
    DateTime? targetDate,
  }) async {
    try {
      final res = await dio.post<dynamic>(
        ApiEndpoint.savingsGoals,
        data: {
          'name': name.trim(),
          if (target != null && target > 0) 'target_amount': target,
          if (targetDate != null) 'target_date': Formatter.ymd(targetDate),
        },
      );

      final data = _asMap(res.data)['data'];
      final id = data is Map ? data['id']?.toString() : null;

      if (id == null || id.isEmpty) {
        throw const FormatException('Respons tambah target tidak berisi ID.');
      }
      return id;
    } on DioException catch (e) {
      throw mapDioException(e);
    }
  }

  /// POST /api/wishlists/{id}/move-to-savings
  @override
  Future<void> addWishlistTarget({
    required String id,
    required String name,
    required int target,
    required int saved,
    String? link,
  }) async {
    try {
      await dio.post<dynamic>(
        '${ApiEndpoint.wishlists}/${Uri.encodeComponent(id)}/move-to-savings',
        data: const {'notify_when_sufficient': true},
      );
    } on DioException catch (e) {
      throw mapDioException(e);
    }
  }

  // ---------------------------------------------------------------------

  /// Target bernama "Wishlist" adalah wadah wishlist, bukan target biasa.
  SavingsTargetModel _flagWishlist(SavingsTargetModel t) {
    if (t.name.trim().toLowerCase() != _wishlistGoalName) return t;
    return SavingsTargetModel(
      id: t.id,
      name: t.name,
      saved: t.saved,
      target: t.target,
      isWishlist: true,
      link: t.link,
    );
  }

  int _savingsWalletBalance(dynamic body) {
    var value = _decode(body);
    if (value is Map) value = _decode(value['data']);
    if (value is Map) value = _decode(value['data']);
    if (value is! List) return 0;

    for (final item in value) {
      if (item is! Map) continue;
      final name = item['name']?.toString().trim().toLowerCase();
      if (name == _savingsWalletName) {
        return num.tryParse(item['balance']?.toString() ?? '')?.toInt() ?? 0;
      }
    }
    return 0;
  }

  Map<String, dynamic> _asMap(dynamic value) {
    final decoded = _decode(value);
    if (decoded is Map<String, dynamic>) return decoded;
    if (decoded is Map) return Map<String, dynamic>.from(decoded);
    throw const FormatException('Respons tabungan bukan objek JSON.');
  }

  dynamic _decode(dynamic value) {
    if (value is! String) return value;
    final text = value.trim();
    if (text.isEmpty) return null;
    try {
      return jsonDecode(text);
    } on FormatException {
      throw const FormatException('Respons API bukan JSON valid.');
    }
  }
}