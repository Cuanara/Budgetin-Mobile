class BudgetCategory {
  const BudgetCategory({
    required this.id,
    required this.name,
    required this.percent,
    this.spent = 0,
  });

  final String id;
  final String name;

  /// Jatah dari pemasukan, dalam persen (0-100).
  final int percent;

  /// Total yang sudah dipakai bulan ini (rupiah).
  final int spent;
}