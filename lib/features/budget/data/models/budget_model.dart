import '../../domain/entities/budget_category.dart';
import '../../domain/repositories/budget_repository.dart';

int _toInt(dynamic value) {
  if (value is num) return value.toInt();
  if (value == null) return 0;

  final text = value.toString().trim();
  final number = num.tryParse(text);

  if (number != null) return number.toInt();

  final digits = text.replaceAll(RegExp(r'[^0-9-]'), '');
  return int.tryParse(digits) ?? 0;
}

dynamic _firstValue(
  Map<String, dynamic> json,
  List<String> keys,
) {
  for (final key in keys) {
    if (json[key] != null) return json[key];
  }
  return null;
}

Map<String, dynamic> _toJsonMap(Map value) {
  return {
    for (final entry in value.entries)
      entry.key.toString(): entry.value,
  };
}

class BudgetCategoryModel {
  const BudgetCategoryModel({
    required this.id,
    required this.name,
    required this.percent,
    this.categoryId,
    this.spent = 0,
  });

  /// ID alokasi dari allocations[].id.
  final String id;

  /// ID kategori katalog dari allocations[].category_id.
  final String? categoryId;

  final String name;
  final int percent;
  final int spent;

  factory BudgetCategoryModel.fromJson(Map<String, dynamic> json) {
    final rawCategoryId = json['category_id']?.toString().trim();

    return BudgetCategoryModel(
      id: (_firstValue(json, const ['id', 'allocation_id']) ?? '')
          .toString(),
      categoryId: rawCategoryId == null || rawCategoryId.isEmpty
          ? null
          : rawCategoryId,
      name: (_firstValue(json, const ['name', 'category_name']) ?? '')
          .toString(),
      percent: _toInt(
        _firstValue(json, const ['percentage', 'percent']),
      ),
      spent: _toInt(
        _firstValue(json, const ['spent_amount', 'spent']),
      ),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'category_id': categoryId,
        'name': name,
        'percent': percent,
        'spent': spent,
      };

  BudgetCategoryModel copyWith({int? percent}) {
    return BudgetCategoryModel(
      id: id,
      categoryId: categoryId,
      name: name,
      percent: percent ?? this.percent,
      spent: spent,
    );
  }

  BudgetCategory toEntity() => BudgetCategory(
        id: id,
        categoryId: categoryId,
        name: name,
        percent: percent,
        spent: spent,
      );
}

class BudgetOverviewModel {
  const BudgetOverviewModel({
    required this.income,
    required this.categories,
    this.month = 0,
    this.year = 0,
    this.budgetWalletBalance,
  });

  final int income;
  final List<BudgetCategoryModel> categories;
  final int month;
  final int year;
  final int? budgetWalletBalance;

  factory BudgetOverviewModel.fromJson(
    Map<String, dynamic> json, {
    int? budgetWalletBalance,
  }) {
    final rawData = json['data'];
    final data = rawData is Map ? _toJsonMap(rawData) : json;

    final rawAllocations = _firstValue(
      data,
      const ['allocations', 'categories'],
    );

    final categories = <BudgetCategoryModel>[];

    if (rawAllocations is List) {
      for (final row in rawAllocations) {
        if (row is Map) {
          categories.add(
            BudgetCategoryModel.fromJson(_toJsonMap(row)),
          );
        }
      }
    }

    return BudgetOverviewModel(
      income: _toInt(
        _firstValue(data, const ['total_income', 'income']),
      ),
      month: _toInt(data['month']),
      year: _toInt(data['year']),
      categories: categories,
      budgetWalletBalance: budgetWalletBalance,
    );
  }

  Map<String, dynamic> toJson() => {
        'income': income,
        'month': month,
        'year': year,
        'categories': categories.map((item) => item.toJson()).toList(),
        'budget_wallet_balance': budgetWalletBalance,
      };

  BudgetOverview toEntity() => BudgetOverview(
        income: income,
        month: month,
        year: year,
        categories: categories.map((item) => item.toEntity()).toList(),
        budgetWalletBalance: budgetWalletBalance,
        allocationCategoryIds: {
          for (final category in categories)
            if (category.id.isNotEmpty &&
                category.categoryId != null &&
                category.categoryId!.isNotEmpty)
              category.id: category.categoryId!,
        },
      );
}