import '../../domain/entities/yearly_expense.dart';

class MonthCategoryExpenseModel {
  const MonthCategoryExpenseModel({required this.name, required this.amount});

  final String name;
  final int amount;

  MonthCategoryExpense toEntity() =>
      MonthCategoryExpense(name: name, amount: amount);
}

class MonthlyExpenseModel {
  const MonthlyExpenseModel({
    required this.month,
    required this.percent,
    required this.total,
    required this.categories,
  });

  final int month;
  final double percent;
  final int total;
  final List<MonthCategoryExpenseModel> categories;

  MonthlyExpense toEntity() => MonthlyExpense(
        month: month,
        percent: percent,
        total: total,
        categories: (categories.map((e) => e.toEntity()).toList()
          ..sort((a, b) => b.amount.compareTo(a.amount))),
      );
}

class YearlyExpenseModel {
  const YearlyExpenseModel({
    required this.year,
    required this.total,
    required this.budgetUsedPercent,
    required this.months,
  });

  final int year;
  final int total;
  final double budgetUsedPercent;
  final List<MonthlyExpenseModel> months;

  YearlyExpense toEntity() => YearlyExpense(
        year: year,
        total: total,
        budgetUsedPercent: budgetUsedPercent,
        months: months.map((e) => e.toEntity()).toList(),
      );
}