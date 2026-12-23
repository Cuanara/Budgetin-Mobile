import 'package:budgetin_mobile/core/config/api_endpoint.dart';
import 'package:budgetin_mobile/core/network/dio_error_mapper.dart';
import 'package:dio/dio.dart';

import '../../domain/entities/wishlist.dart';
import '../../domain/entities/wishlist_input.dart';
import '../models/wishlist_model.dart';

abstract class WishlistRemoteDataSource {
  Future<List<WishlistModel>> getAll();

  Future<WishlistModel> getById(String id);

  Future<void> create(WishlistInput input);

  Future<void> confirmPurchase(String id);

  Future<void> archive(String id);

  Future<void> delete(String id);

  Future<void> setReminder(String id, bool enabled);

  Future<void> restore(String id);
}

class WishlistRemoteDataSourceImpl implements WishlistRemoteDataSource {
  WishlistRemoteDataSourceImpl(this._dio);

  final Dio _dio;

  @override
  Future<List<WishlistModel>> getAll() async {
    // Ambil tab aktif dan arsip supaya keduanya tersedia di controller.
    final responses = await Future.wait<Response<dynamic>>([
      _dio.get<dynamic>(
        ApiEndpoint.wishlists,
        queryParameters: const {'tab': 'active'},
      ),
      _dio.get<dynamic>(
        ApiEndpoint.wishlists,
        queryParameters: const {'tab': 'archived'},
      ),
    ]);

    const tabNames = ['active', 'archived'];
    final resultById = <String, WishlistModel>{};

    for (var index = 0; index < responses.length; index++) {
      final rows = _extractRows(responses[index].data);

      for (final row in rows) {
        if (row is! Map) continue;

        final json = _toJsonMap(row);
        final status = json['status'] ?? json['wishlist_status'];

        // Gunakan tab sebagai status fallback bila API tidak mengirim status.
        if (status == null || status.toString().trim().isEmpty) {
          json['status'] = tabNames[index];
        }

        final model = WishlistModel.fromJson(json);
        if (model.id.isNotEmpty) {
          resultById[model.id] = model;
        }
      }
    }

    return resultById.values.toList();
  }

  @override
  Future<WishlistModel> getById(String id) async {
    final response = await _dio.get<dynamic>(
      ApiEndpoint.wishlistById(id),
    );

    final json = _extractWishlistObject(response.data);
    return WishlistModel.fromJson(json);
  }

  @override
  Future<void> create(WishlistInput input) async {
    final body = <String, dynamic>{
      'item_name': input.name,
      'category': input.category == WishlistCategory.goods
          ? 'Barang'
          : 'Non Barang',
      'price': input.targetAmount,
      'target_budget': input.targetAmount,
      'delay_days': input.delayDays,
    };

    final link = input.link?.trim();
    if (link != null && link.isNotEmpty) {
      body['purchase_url'] = link;
    }

    await _dio.post<dynamic>(
      ApiEndpoint.wishlists,
      data: body,
    );
  }

  @override
  Future<void> confirmPurchase(String id) async {
    await _dio.post<dynamic>(
      ApiEndpoint.confirmWishlistPurchase(id),
      data: const {'purchased': true},
    );
  }

  @override
  Future<void> archive(String id) async {
    await _dio.post<dynamic>(
      ApiEndpoint.archiveWishlist(id),
    );
  }

  @override
  Future<void> restore(String id) async {
    await _dio.post<dynamic>(
      ApiEndpoint.unarchiveWishlist(id),
      data: const {'delay_days': null},
    );
  }

  @override
  Future<void> delete(String id) async {
    await _dio.delete<dynamic>(
      ApiEndpoint.wishlistById(id),
    );
  }

  @override
  Future<void> setReminder(String id, bool enabled) async {
    try {
      await _dio.post<dynamic>(
        '${ApiEndpoint.wishlistById(id)}/move-to-savings',
        data: {'notify_when_sufficient': enabled},
      );
    } on DioException catch (e) {
      throw mapDioException(e);
    }
  }

  List<dynamic> _extractRows(dynamic payload) {
    final rows = _findList(payload);

    if (rows == null) {
      throw const FormatException(
        'Response API tidak berisi daftar Wishlist.',
      );
    }

    return rows;
  }

  List<dynamic>? _findList(dynamic value) {
    if (value is List) return value;
    if (value is! Map) return null;

    final map = _toJsonMap(value);

    for (final key in const [
      'data',
      'wishlists',
      'wishlist',
      'items',
      'results',
    ]) {
      if (!map.containsKey(key)) continue;

      final rows = _findList(map[key]);
      if (rows != null) return rows;
    }

    return null;
  }

  Map<String, dynamic> _extractWishlistObject(dynamic payload) {
    final result = _findWishlistObject(payload);

    if (result == null) {
      throw const FormatException(
        'Response API tidak berisi detail Wishlist.',
      );
    }

    return result;
  }

  Map<String, dynamic>? _findWishlistObject(dynamic value) {
    if (value is! Map) return null;

    final map = _toJsonMap(value);

    // Dukung response berbungkus seperti data.wishlist atau data.
    for (final key in const ['data', 'wishlist', 'item']) {
      final nested = map[key];
      if (nested is Map) {
        final result = _findWishlistObject(nested);
        if (result != null) return result;
      }
    }

    // Kenali object Wishlist langsung.
    if (map.containsKey('id') ||
        map.containsKey('wishlist_id') ||
        map.containsKey('item_name') ||
        map.containsKey('name')) {
      return map;
    }

    return null;
  }

  Map<String, dynamic> _toJsonMap(Map value) {
    return {
      for (final entry in value.entries)
        entry.key.toString(): entry.value,
    };
  }
}