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

  /// [percentOverride] dipakai kalau backend tidak mengirim persen budget.
  MonthlyExpense toEntity({double? percentOverride}) {
    final cats = categories.map((e) => e.toEntity()).toList()
      ..sort((a, b) => b.amount.compareTo(a.amount));

    return MonthlyExpense(
      month: month,
      percent: percentOverride ?? percent,
      total: total,
      // Backend belum mengirim rincian kategori: tampilkan satu baris total
      // supaya popup tidak salah menulis "belum ada pengeluaran".
      // Hapus dua baris di bawah ini kalau backend sudah mengirim kategori.
      categories: (cats.isEmpty && total > 0)
          ? [MonthCategoryExpense(name: 'Total pengeluaran', amount: total)]
          : cats,
    );
  }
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

  YearlyExpense toEntity() {
    // Kalau backend hanya mengirim total per bulan (persen semuanya 0),
    // tinggi batang dihitung relatif terhadap bulan terbesar.
    final needsScaling =
        months.every((m) => m.percent <= 0) && months.any((m) => m.total > 0);
    final maxTotal = months.fold<int>(
      0,
      (max, m) => m.total > max ? m.total : max,
    );

    return YearlyExpense(
      year: year,
      total: total,
      budgetUsedPercent: budgetUsedPercent,
      months: [
        for (final m in months)
          m.toEntity(
            percentOverride: needsScaling ? m.total / maxTotal * 100 : null,
          ),
      ],
    );
  }
}