import 'package:dartz/dartz.dart' show Either, Unit;
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';

import '../../../../core/errors/failure.dart';
import '../../../../core/usecase/usecase.dart';
import '../../domain/entities/add_category_input.dart';
import '../../domain/entities/budget_category.dart';
import '../../domain/usecases/add_budget_category_usecase.dart';
import '../../domain/usecases/delete_budget_category_usecase.dart';
import '../../domain/usecases/get_budget_usecase.dart';
import '../../domain/usecases/update_income_usecase.dart';

class BudgetController extends GetxController {
  BudgetController(this._get, this._updateIncome, this._add, this._delete);

  final GetBudgetUseCase _get;
  final UpdateIncomeUseCase _updateIncome;
  final AddBudgetCategoryUseCase _add;
  final DeleteBudgetCategoryUseCase _delete;

  final income = 0.obs;
  final categories = <BudgetCategory>[].obs;
  final isLoading = true.obs;
  final errorMessage = RxnString();

  int get totalPercent => categories.fold<int>(0, (s, c) => s + c.percent);

  /// Nominal alokasi satu kategori dari pemasukan.
  int allocationOf(BudgetCategory c) => income.value * c.percent ~/ 100;

  @override
  void onInit() {
    super.onInit();
    load();
  }

  Future<void> load({bool silent = false}) async {
    if (!silent) isLoading.value = true;
    errorMessage.value = null;

    final result = await _get(const NoParams());
    result.fold(
      (failure) {
        errorMessage.value = failure.message;
        debugPrint('❌ [Budget] load gagal: ${failure.message}');
      },
      (data) {
        income.value = data.income;
        categories.assignAll(data.categories);
        debugPrint('✅ [Budget] load: ${data.categories.length} kategori');
      },
    );

    isLoading.value = false;
  }

  /// Semua aksi mengembalikan null kalau berhasil, atau pesan error.
  Future<String?> setIncome(int value) {
    if (value <= 0) return Future.value('Pemasukan harus lebih dari 0');
    return _run(() => _updateIncome(value));
  }

  Future<String?> addCategory(AddCategoryInput input) => _run(() => _add(input));

  Future<String?> removeCategory(String id) => _run(() => _delete(id));

  Future<String?> _run(Future<Either<Failure, Unit>> Function() action) async {
    final result = await action();
    String? error;
    result.fold((failure) => error = failure.message, (_) {});
    if (error != null) {
      debugPrint('❌ [Budget] aksi gagal: $error');
      return error;
    }
    await load(silent: true);
    return null;
  }
}