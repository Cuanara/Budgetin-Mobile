import '../../domain/entities/budget_category.dart';
import '../../domain/repositories/budget_repository.dart';

int _toInt(dynamic v) {
  if (v is num) return v.toInt();
  return num.tryParse(v?.toString() ?? '')?.toInt() ?? 0;
}

class BudgetCategoryModel {
  const BudgetCategoryModel({
    required this.id,
    required this.name,
    required this.percent,
    this.spent = 0,
  });

  final String id;
  final String name;
  final int percent;
  final int spent;

  factory BudgetCategoryModel.fromJson(Map<String, dynamic> json) {
    return BudgetCategoryModel(
      id: json['id'].toString(),
      name: json['name']?.toString() ?? '',
      percent: _toInt(json['percent']),
      spent: _toInt(json['spent']),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'percent': percent,
        'spent': spent,
      };

  BudgetCategoryModel copyWith({int? percent}) => BudgetCategoryModel(
        id: id,
        name: name,
        percent: percent ?? this.percent,
        spent: spent,
      );

  BudgetCategory toEntity() =>
      BudgetCategory(id: id, name: name, percent: percent, spent: spent);
}

class BudgetOverviewModel {
  const BudgetOverviewModel({required this.income, required this.categories});

  final int income;
  final List<BudgetCategoryModel> categories;

  factory BudgetOverviewModel.fromJson(Map<String, dynamic> json) {
    final list = (json['categories'] as List<dynamic>? ?? []);
    return BudgetOverviewModel(
      income: _toInt(json['income']),
      categories: list
          .map((e) => BudgetCategoryModel.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }

  Map<String, dynamic> toJson() => {
        'income': income,
        'categories': categories.map((e) => e.toJson()).toList(),
      };

  BudgetOverview toEntity() => BudgetOverview(
        income: income,
        categories: categories.map((e) => e.toEntity()).toList(),
      );
}