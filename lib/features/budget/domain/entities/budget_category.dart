class BudgetCategory {
  const BudgetCategory({
    required this.id,
    required this.name,
    required this.percent,
    this.categoryId,
    this.spent = 0,
  });

  /// ID alokasi dari allocations[].id.
  /// Digunakan untuk menghapus alokasi atau sebagai source_allocation_id.
  final String id;

  /// ID kategori katalog dari allocations[].category_id.
  /// Bisa null untuk alokasi yang tidak terhubung ke kategori katalog.
  final String? categoryId;

  final String name;

  /// Jatah dari pemasukan, dalam persen (0–100).
  final int percent;

  /// Total yang sudah dipakai bulan ini (rupiah).
  final int spent;
}