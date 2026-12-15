import 'dart:convert';

import 'package:budgetin_mobile/features/budget/domain/entities/category_option.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/entities/add_category_input.dart';
import '../../domain/entities/rollover.dart';
import '../models/budget_model.dart';
import 'budget_remote_datasource.dart';

/// Budget disimpan permanen di perangkat. Dipakai selama slicing.
/// Aturan "total jatah 100%" di sini meniru apa yang nanti dikerjakan backend.
class BudgetLocalDataSource implements BudgetRemoteDataSource {
  BudgetLocalDataSource(this.prefs);

  final SharedPreferences prefs;

  static const _key = 'local_budget_v2';

  BudgetOverviewModel _read() {
    final raw = prefs.getString(_key);
    if (raw == null) {
      final seed = _seed();
      _write(seed);
      return seed;
    }

    final data = BudgetOverviewModel.fromJson(
      jsonDecode(raw) as Map<String, dynamic>,
    );
    final fixed = _normalize(data.categories);

    final changed =
        fixed.length != data.categories.length ||
        [
          for (var i = 0; i < fixed.length; i++)
            fixed[i].percent != data.categories[i].percent,
        ].any((e) => e);

    final result = BudgetOverviewModel(income: data.income, categories: fixed);
    if (changed) {
      _write(result);
      debugPrint('🔧 [LOCAL] budget dirapikan jadi total 100%');
    }
    return result;
  }

  Future<void> _write(BudgetOverviewModel data) async {
    await prefs.setString(_key, jsonEncode(data.toJson()));
  }

  BudgetOverviewModel _seed() => const BudgetOverviewModel(
    income: 3000000,
    categories: [
      BudgetCategoryModel(id: '1', name: 'Makan', percent: 50),
      BudgetCategoryModel(id: '2', name: 'Transportasi', percent: 30),
      BudgetCategoryModel(id: '3', name: 'Jajan', percent: 20),
    ],
  );

  @override
  Future<BudgetOverviewModel> getOverview() async {
    await Future<void>.delayed(const Duration(milliseconds: 200));
    final data = _read();
    debugPrint(
      '✅ [LOCAL] budget getOverview: ${data.categories.length} kategori',
    );
    return data;
  }

  @override
  Future<void> updateIncome(int income) async {
    final data = _read();
    await _write(
      BudgetOverviewModel(income: income, categories: data.categories),
    );
    debugPrint('✅ [LOCAL] budget income = $income');
  }

  @override
  Future<void> addCategory(AddCategoryInput input) async {
    await Future<void>.delayed(const Duration(milliseconds: 200));
    final data = _read();

    final categories = [
      for (final c in data.categories)
        c.id == input.takeFromId
            ? c.copyWith(
                percent: (c.percent - input.percent).clamp(0, 100).toInt(),
              )
            : c,
      BudgetCategoryModel(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        name: input.name,
        percent: input.percent,
      ),
    ];

    await _write(
      BudgetOverviewModel(income: data.income, categories: categories),
    );
    debugPrint('✅ [LOCAL] budget add: "${input.name}" ${input.percent}%');
  }

  @override
  Future<void> deleteCategory(String id) async {
    await Future<void>.delayed(const Duration(milliseconds: 200));
    final data = _read();

    final target = data.categories.where((c) => c.id == id).firstOrNull;
    if (target == null) return;

    var rest = data.categories.where((c) => c.id != id).toList();

    if (rest.isNotEmpty && target.percent > 0) {
      final restTotal = rest.fold<int>(0, (s, c) => s + c.percent);

      if (restTotal == 0) {
        // Semua sisa 0%: berikan ke kategori pertama
        rest[0] = rest[0].copyWith(percent: target.percent);
      } else {
        // Bagi proporsional, sisa pembulatan diberikan ke kategori terbesar
        final adds = [
          for (final c in rest) target.percent * c.percent ~/ restTotal,
        ];
        final leftover = target.percent - adds.fold<int>(0, (s, a) => s + a);

        var biggest = 0;
        for (var i = 1; i < rest.length; i++) {
          if (rest[i].percent > rest[biggest].percent) biggest = i;
        }
        adds[biggest] += leftover;

        rest = [
          for (var i = 0; i < rest.length; i++)
            rest[i].copyWith(percent: rest[i].percent + adds[i]),
        ];
      }
    }

    await _write(BudgetOverviewModel(income: data.income, categories: rest));
    debugPrint('✅ [LOCAL] budget delete: ${target.name}');
  }

  @override
  Future<List<CategoryOption>> getCategoryOptions() async {
    return const [
      CategoryOption(id: 'cat-makan', name: 'Makan'),
      CategoryOption(id: 'cat-transportasi', name: 'Transportasi'),
      CategoryOption(id: 'cat-belanja', name: 'Belanja'),
      CategoryOption(id: 'cat-tagihan', name: 'Tagihan'),
      CategoryOption(id: 'cat-pendidikan', name: 'Pendidikan'),
      CategoryOption(id: 'cat-kesehatan', name: 'Kesehatan'),
      CategoryOption(id: 'cat-hiburan', name: 'Hiburan'),
    ];
  }

  // ---------------------------------------------------------------------
  // Rollover: mode lokal tidak punya data sisa budget
  // ---------------------------------------------------------------------

  @override
  Future<RolloverCheck> checkRollover() async {
    return const RolloverCheck(
      hasRollover: false,
      remaining: 0,
      income: 0,
      used: 0,
      month: 0,
      year: 0,
    );
  }

  @override
  Future<void> rollover(RolloverRequest request) async {
    throw UnsupportedError('Rollover hanya tersedia lewat API.');
  }

  @override
  Future<List<RolloverHistoryItem>> getRolloverHistory() async {
    return const [];
  }

  /// Pastikan total jatah selalu 100%. Selisih dibagi proporsional.
  List<BudgetCategoryModel> _normalize(List<BudgetCategoryModel> list) {
    if (list.isEmpty) return list;

    final total = list.fold<int>(0, (s, c) => s + c.percent);
    if (total == 100) return list;

    if (total <= 0) {
      return [
        list.first.copyWith(percent: 100),
        ...list.skip(1).map((c) => c.copyWith(percent: 0)),
      ];
    }

    final gap = 100 - total;
    final adds = [for (final c in list) gap * c.percent ~/ total];
    final leftover = gap - adds.fold<int>(0, (s, a) => s + a);

    var biggest = 0;
    for (var i = 1; i < list.length; i++) {
      if (list[i].percent > list[biggest].percent) biggest = i;
    }
    adds[biggest] += leftover;

    return [
      for (var i = 0; i < list.length; i++)
        list[i].copyWith(percent: list[i].percent + adds[i]),
    ];
  }
}