class CategoryExpense {
  const CategoryExpense({required this.name, required this.percent});

  final String name;
  final double percent; // 0 - 100
}

class DashboardSummary {
  const DashboardSummary({
    required this.userName,
    required this.balance,
    this.balanceBadge,
    required this.balanceNote,
    required this.savings,
    required this.savingsNote,
    required this.monthlyExpense,
    required this.budgetUsedPercent,
    required this.categoryExpenses,
    required this.spendingPercent,
    required this.spendingAmount,
    required this.spendingCaption,
  });

  final String userName;
  final int balance;
  final String? balanceBadge;
  final String balanceNote;
  final int savings;
  final String savingsNote;
  final int monthlyExpense;
  final double budgetUsedPercent;
  final List<CategoryExpense> categoryExpenses;
  final double spendingPercent;
  final int spendingAmount;
  final String spendingCaption;
}