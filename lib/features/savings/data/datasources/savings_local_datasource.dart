import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/savings_model.dart';
import 'savings_remote_datasource.dart';

/// Tabungan disimpan permanen di perangkat.
/// Dipakai untuk mode lokal/slicing.
class SavingsLocalDataSource implements SavingsRemoteDataSource {
  SavingsLocalDataSource(this.prefs);

  final SharedPreferences prefs;

  static const _key = 'local_savings';

  SavingsOverviewModel _read() {
    final raw = prefs.getString(_key);

    if (raw == null) {
      final seed = _seed();
      _write(seed);
      return seed;
    }

    return SavingsOverviewModel.fromJson(
      jsonDecode(raw) as Map<String, dynamic>,
    );
  }

  Future<void> _write(SavingsOverviewModel data) async {
    await prefs.setString(_key, jsonEncode(data.toJson()));
  }

  SavingsOverviewModel _seed() => const SavingsOverviewModel(
        balance: 2350000,
        targets: [
          SavingsTargetModel(
            id: '1',
            name: 'Dana darurat',
            saved: 4500000,
            target: 6000000,
          ),
          SavingsTargetModel(
            id: '2',
            name: 'Liburan Bali',
            saved: 3200000,
            target: 8000000,
          ),
          SavingsTargetModel(
            id: '3',
            name: 'Laptop baru',
            saved: 1750000,
            target: 12000000,
          ),
          SavingsTargetModel(
            id: 'w1',
            name: 'Sepatu lari',
            saved: 1000000,
            target: 1000000,
            isWishlist: true,
            link: 'https://tokopedia.com/sepatu-lari',
          ),
          SavingsTargetModel(
            id: 'w2',
            name: 'Headphone',
            saved: 744000,
            target: 1200000,
            isWishlist: true,
          ),
          SavingsTargetModel(
            id: 'w3',
            name: 'Tas ransel',
            saved: 180000,
            target: 600000,
            isWishlist: true,
          ),
        ],
      );

  @override
  Future<SavingsOverviewModel> getOverview() async {
    await Future<void>.delayed(const Duration(milliseconds: 200));

    final data = _read();
    debugPrint('✅ [LOCAL] savings getOverview: ${data.targets.length} target');

    return data;
  }

  @override
  Future<String> addTarget(
    String name,
    int? target, {
    DateTime? targetDate,
  }) async {
    // targetDate tidak disimpan oleh datasource lokal.
    // Parameter ini ada supaya signature cocok dengan interface remote.
    await Future<void>.delayed(const Duration(milliseconds: 200));

    final data = _read();
    final id = DateTime.now().millisecondsSinceEpoch.toString();

    await _write(
      SavingsOverviewModel(
        balance: data.balance,
        targets: [
          ...data.targets.where((target) => !target.isWishlist),
          SavingsTargetModel(
            id: id,
            name: name,
            saved: 0,
            target: target,
          ),
          ...data.targets.where((target) => target.isWishlist),
        ],
      ),
    );

    debugPrint('✅ [LOCAL] savings addTarget: "$name"');

    return id;
  }

  @override
  Future<void> deposit(String targetId, int amount) async {
    await Future<void>.delayed(const Duration(milliseconds: 300));

    final data = _read();

    if (amount <= 0) {
      throw Exception('Nominal setoran tidak valid');
    }

    if (amount > data.balance) {
      throw Exception('Saldo tidak cukup');
    }

    await _write(
      SavingsOverviewModel(
        balance: data.balance - amount,
        targets: [
          for (final target in data.targets)
            target.id == targetId
                ? target.copyWith(saved: target.saved + amount)
                : target,
        ],
      ),
    );

    debugPrint('✅ [LOCAL] savings deposit: $amount -> $targetId');
  }

  @override
  Future<void> addWishlistTarget({
    required String id,
    required String name,
    required int target,
    required int saved,
    String? link,
  }) async {
    final data = _read();
    final wishlistId = 'w-$id';

    if (data.targets.any((target) => target.id == wishlistId)) {
      return;
    }

    await _write(
      SavingsOverviewModel(
        balance: data.balance,
        targets: [
          ...data.targets,
          SavingsTargetModel(
            id: wishlistId,
            name: name,
            saved: saved,
            target: target,
            isWishlist: true,
            link: link,
          ),
        ],
      ),
    );

    debugPrint('✅ [LOCAL] savings wishlist dipindah: "$name"');
  }
}