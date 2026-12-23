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
  BudgetController(
    this._get,
    this._updateIncome,
    this._add,
    this._delete,
  );

  final GetBudgetUseCase _get;
  final UpdateIncomeUseCase _updateIncome;
  final AddBudgetCategoryUseCase _add;
  final DeleteBudgetCategoryUseCase _delete;

  /// Total pemasukan yang menjadi dasar alokasi dari GET /budgets.
  final income = 0.obs;

  /// Saldo sebenarnya di wallet Budget Bulanan dari GET /wallets.
  /// Dipisahkan dari pemasukan karena ini bukan dasar perhitungan alokasi.
  final Rxn<int> budgetWalletBalance = Rxn<int>();

  final categories = <BudgetCategory>[].obs;
  final isLoading = true.obs;
  final errorMessage = RxnString();

  final budgetMonth = 0.obs;
  final budgetYear = 0.obs;

  int get totalPercent =>
      categories.fold<int>(0, (sum, category) => sum + category.percent);

  int get availablePercent => (100 - totalPercent).clamp(0, 100);

  // Angka saldo wallet Budget yang ditampilkan.
  int get budgetAmount => budgetWalletBalance.value ?? 0;

  // Alokasi tetap dihitung dari pemasukan, bukan saldo wallet
  // yang berkurang setiap kali ada pengeluaran.
  int allocationOf(BudgetCategory category) =>
      income.value * category.percent ~/ 100;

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
        budgetWalletBalance.value = data.budgetWalletBalance;
        budgetMonth.value = data.month;
        budgetYear.value = data.year;
        categories.assignAll(data.categories);

        debugPrint(
          '[Budget] periode=${data.month}/${data.year}, '
          'income=${data.income}, '
          'saldo wallet Budget=${data.budgetWalletBalance}, '
          'kategori=${data.categories.length}',
        );
      },
    );

    isLoading.value = false;
  }

  Future<String?> setIncome(int value) {
    if (value <= 0) {
      return Future.value('Pemasukan harus lebih dari 0.');
    }

    return _run(() => _updateIncome(value));
  }

  Future<String?> addCategory(AddCategoryInput input) {
    final month = input.month ?? budgetMonth.value;
    final year = input.year ?? budgetYear.value;

    if (month < 1 || month > 12 || year <= 0) {
      return Future.value(
        'Periode budget belum tersedia. Muat ulang data budget terlebih dahulu.',
      );
    }

    if (input.name.trim().isEmpty) {
      return Future.value('Nama kategori harus diisi.');
    }

    if (input.percent <= 0 || input.percent > 100) {
      return Future.value('Persentase harus antara 1 sampai 100.');
    }

    final needed = input.percent - availablePercent;
    final sourceCategoryId = input.takeFromId.trim();
    final sourceAllocationId = input.sourceAllocationId?.trim();

    final hasSourceAllocation =
        sourceAllocationId != null && sourceAllocationId.isNotEmpty;

    if (sourceCategoryId.isNotEmpty && !hasSourceAllocation) {
      return Future.value(
        'ID alokasi sumber belum tersedia. Muat ulang data budget.',
      );
    }

    if (hasSourceAllocation) {
      BudgetCategory? source;

      for (final category in categories) {
        if (category.id == sourceAllocationId) {
          source = category;
          break;
        }
      }

      if (source == null) {
        return Future.value(
          'Kategori sumber tidak ditemukan. Muat ulang data budget.',
        );
      }

      if (needed > 0 && source.percent < needed) {
        return Future.value('Jatah kategori sumber tidak mencukupi.');
      }

      if (sourceCategoryId.isNotEmpty &&
          source.categoryId != sourceCategoryId) {
        return Future.value(
          'ID kategori sumber tidak cocok. Muat ulang data budget.',
        );
      }
    } else if (needed > 0) {
      return Future.value(
        'Sisa jatah budget tidak cukup. Pilih kategori sumber jatah.',
      );
    }

    final inputWithPeriod = input.copyWith(
      month: month,
      year: year,
    );

    return _run(() => _add(inputWithPeriod));
  }

  Future<String?> removeCategory(String id) {
    return _run(() => _delete(id));
  }

  Future<String?> _run(
    Future<Either<Failure, Unit>> Function() action,
  ) async {
    final result = await action();

    String? error;

    result.fold(
      (failure) => error = failure.message,
      (_) {},
    );

    if (error != null) {
      debugPrint('❌ [Budget] aksi gagal: $error');
      return error;
    }

    await load(silent: true);
    return null;
  }
}