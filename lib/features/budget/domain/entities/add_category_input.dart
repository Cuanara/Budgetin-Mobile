class AddCategoryInput {
  const AddCategoryInput({
    required this.name,
    required this.percent,
    required this.takeFromId,
    this.categoryId,
    this.sourceAllocationId,
    this.month,
    this.year,
  });

  final String name;
  final int percent;

  /// ID kategori sumber yang jatahnya dikurangi.
  /// Dipetakan ke source_category_id.
  final String takeFromId;

  /// ID kategori yang akan dialokasikan.
  final String? categoryId;

  /// ID alokasi sumber yang jatahnya dikurangi.
  final String? sourceAllocationId;

  /// Controller mengisi dari hasil GET /budgets jika belum diberikan.
  final int? month;
  final int? year;

  AddCategoryInput copyWith({
    String? name,
    int? percent,
    String? takeFromId,
    String? categoryId,
    String? sourceAllocationId,
    int? month,
    int? year,
  }) {
    return AddCategoryInput(
      name: name ?? this.name,
      percent: percent ?? this.percent,
      takeFromId: takeFromId ?? this.takeFromId,
      categoryId: categoryId ?? this.categoryId,
      sourceAllocationId: sourceAllocationId ?? this.sourceAllocationId,
      month: month ?? this.month,
      year: year ?? this.year,
    );
  }
}