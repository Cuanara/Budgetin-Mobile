class AddCategoryInput {
  const AddCategoryInput({
    required this.name,
    required this.percent,
    required this.takeFromId,
  });

  final String name;
  final int percent;

  /// Kategori yang jatahnya dikurangi untuk kategori baru ini.
  final String takeFromId;
}