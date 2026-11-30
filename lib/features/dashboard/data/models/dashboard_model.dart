import '../../domain/entities/dashboard_summary.dart';

class CategoryExpenseModel {
  const CategoryExpenseModel({required this.name, required this.percent});

  final String name;
  final double percent;

  CategoryExpense toEntity() => CategoryExpense(name: name, percent: percent);
}

class DashboardModel {
  const DashboardModel({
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
  final List<CategoryExpenseModel> categoryExpenses;
  final double spendingPercent;
  final int spendingAmount;
  final String spendingCaption;

  DashboardSummary toEntity() => DashboardSummary(
        userName: userName,
        balance: balance,
        balanceBadge: balanceBadge,
        balanceNote: balanceNote,
        savings: savings,
        savingsNote: savingsNote,
        monthlyExpense: monthlyExpense,
        budgetUsedPercent: budgetUsedPercent,
        categoryExpenses: categoryExpenses.map((e) => e.toEntity()).toList(),
        spendingPercent: spendingPercent,
        spendingAmount: spendingAmount,
        spendingCaption: spendingCaption,
      );
}