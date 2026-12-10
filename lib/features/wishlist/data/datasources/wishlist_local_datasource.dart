import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/entities/wishlist.dart';
import '../../domain/entities/wishlist_input.dart';
import '../models/wishlist_model.dart';
import 'wishlist_remote_datasource.dart';

/// Wishlist disimpan permanen di perangkat. Dipakai selama slicing.
class WishlistLocalDataSource implements WishlistRemoteDataSource {
  WishlistLocalDataSource(this.prefs);

  final SharedPreferences prefs;

  static const _key = 'local_wishlists_v2';

  List<WishlistModel> _read() {
    final raw = prefs.getString(_key);
    if (raw == null) {
      final seed = _seed();
      _write(seed);
      return seed;
    }
    final list = jsonDecode(raw) as List<dynamic>;
    return list
        .map((e) => WishlistModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<void> _write(List<WishlistModel> items) async {
    await prefs.setString(
      _key,
      jsonEncode(items.map((e) => e.toJson()).toList()),
    );
  }

  /// Tanggal dibuat relatif terhadap hari ini supaya fase masa tunda selalu beragam.
  List<WishlistModel> _seed() {
    String ago(int days) =>
        DateTime.now().subtract(Duration(days: days)).toIso8601String();

    return [
      WishlistModel(
        id: '1',
        name: 'Sepatu lari',
        link: 'https://tokopedia.com/sepatu-lari',
        targetAmount: 850000,
        savedAmount: 850000,
        category: 'goods',
        delayDays: 14,
        createdAt: ago(20),
        delayDecided: true,
      ),
      WishlistModel(
        id: '2',
        name: 'Headphone',
        targetAmount: 1200000,
        savedAmount: 744000,
        category: 'goods',
        delayDays: 14,
        createdAt: ago(15),
      ),
      WishlistModel(
        id: '3',
        name: 'Tas ransel',
        targetAmount: 600000,
        savedAmount: 180000,
        category: 'goods',
        delayDays: 7,
        createdAt: ago(0),
      ),
      WishlistModel(
        id: '4',
        name: 'Aerok',
        targetAmount: 60000000,
        savedAmount: 59400000,
        category: 'goods',
        delayDays: 14,
        createdAt: ago(
          20,
        ), // masa tunda selesai, belum dijawab -> muncul banner
      ),
      WishlistModel(
        id: '5',
        name: 'White House',
        targetAmount: 2000000000,
        savedAmount: 200000000,
        category: 'non_goods',
        delayDays: 14,
        createdAt: ago(20),
        delayDecided: true,
      ),
      WishlistModel(
        id: '6',
        name: 'Kamera mirrorless',
        targetAmount: 9000000,
        savedAmount: 1000000,
        category: 'goods',
        delayDays: 14,
        createdAt: ago(40),
        status: 'archived',
        delayDecided: true,
      ),
      WishlistModel(
        id: '7',
        name: 'Liburan Bali',
        targetAmount: 5000000,
        savedAmount: 5000000,
        category: 'non_goods',
        delayDays: 7,
        createdAt: ago(60),
        status: 'archived',
        delayDecided: true,
      ),
    ];
  }

  @override
  Future<List<WishlistModel>> getAll() async {
    await Future<void>.delayed(const Duration(milliseconds: 200));
    final items = _read();
    debugPrint('✅ [LOCAL] wishlist getAll: ${items.length} item');
    return items;
  }

  @override
  Future<void> create(WishlistInput input) async {
    await Future<void>.delayed(const Duration(milliseconds: 200));
    final items = _read();
    items.insert(
      0,
      WishlistModel(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        name: input.name,
        link: input.link,
        targetAmount: input.targetAmount,
        savedAmount: 0,
        category: input.category == WishlistCategory.nonGoods
            ? 'non_goods'
            : 'goods',
        delayDays: input.delayDays,
        createdAt: DateTime.now().toIso8601String(),
      ),
    );
    await _write(items);
    debugPrint('✅ [LOCAL] wishlist create: "${input.name}"');
  }

  @override
  Future<void> confirmPurchase(String id) async {
    final items = _read();
    await _write([
      for (final w in items) w.id == id ? w.copyWith(delayDecided: true) : w,
    ]);
    debugPrint('✅ [LOCAL] wishlist confirm: $id');
  }

  @override
  Future<void> archive(String id) async {
    final items = _read();
    await _write([
      for (final w in items)
        w.id == id ? w.copyWith(status: 'archived', delayDecided: true) : w,
    ]);
    debugPrint('✅ [LOCAL] wishlist archive: $id');
  }

  @override
  Future<void> delete(String id) async {
    final items = _read();
    await _write(items.where((w) => w.id != id).toList());
    debugPrint('✅ [LOCAL] wishlist delete: $id');
  }

  @override
  Future<void> setReminder(String id, bool enabled) async {
    final items = _read();
    await _write([
      for (final w in items)
        w.id == id ? w.copyWith(remindWhenFunded: enabled) : w,
    ]);
    debugPrint('✅ [LOCAL] wishlist reminder $id = $enabled');
  }

  @override
  Future<void> restore(String id) async {
    final items = _read();
    await _write([
      for (final w in items) w.id == id ? w.copyWith(status: 'active') : w,
    ]);
    debugPrint('✅ [LOCAL] wishlist restore: $id');
  }

  @override
Future<WishlistModel> getById(String id) async {
  final models = await getAll();

  for (final model in models) {
    if (model.id == id) return model;
  }

  throw StateError('Wishlist tidak ditemukan: $id');
}
}
