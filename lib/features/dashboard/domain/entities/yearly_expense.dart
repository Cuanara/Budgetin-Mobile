class MonthCategoryExpense {
  const MonthCategoryExpense({required this.name, required this.amount});

  final String name;
  final int amount;
}

class MonthlyExpense {
  const MonthlyExpense({
    required this.month, // 1 - 12
    required this.percent, // 0 - 100, terhadap budget bulanan
    required this.total,
    required this.categories, // urut dari terbesar
  });

  final int month;
  final double percent;
  final int total;
  final List<MonthCategoryExpense> categories;
}

class YearlyExpense {
  const YearlyExpense({
    required this.year,
    required this.total,
    required this.budgetUsedPercent,
    required this.months,
  });

  final int year;
  final int total;
  final double budgetUsedPercent;
  final List<MonthlyExpense> months;
}