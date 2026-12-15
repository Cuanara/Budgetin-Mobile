import 'package:budgetin_mobile/features/budget/domain/entities/category_option.dart';
import 'package:dartz/dartz.dart' show Either, Unit;

import '../../../../core/errors/failure.dart';
import '../entities/add_category_input.dart';
import '../entities/budget_category.dart';
import '../entities/rollover.dart';

class BudgetOverview {
  const BudgetOverview({
    required this.income,
    required this.categories,
    this.month = 0,
    this.year = 0,
    this.allocationCategoryIds = const {},
    this.budgetWalletBalance,
  });

  /// Total pemasukan budget bulan ini dari GET /budgets.
  final int income;

  final List<BudgetCategory> categories;
  final int month;
  final int year;

  /// ID alokasi -> ID kategori dari katalog.
  final Map<String, String> allocationCategoryIds;

  /// Saldo aktual wallet "Budget Bulanan" dari GET /wallets.
  /// Null jika wallet tidak ditemukan atau gagal dimuat.
  final int? budgetWalletBalance;
}

abstract class BudgetRepository {
  Future<Either<Failure, BudgetOverview>> getOverview();

  Future<Either<Failure, Unit>> updateIncome(int income);

  Future<Either<Failure, Unit>> addCategory(AddCategoryInput input);

  Future<Either<Failure, Unit>> deleteCategory(String id);

  /// Kategori pengeluaran untuk dropdown tambah kategori.
  Future<Either<Failure, List<CategoryOption>>> getCategoryOptions();

  Future<Either<Failure, RolloverCheck>> checkRollover();

  Future<Either<Failure, Unit>> rollover(RolloverRequest request);

  Future<Either<Failure, List<RolloverHistoryItem>>> getRolloverHistory();
}