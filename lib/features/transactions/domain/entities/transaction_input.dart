enum TransactionKind { income, expense }

/// Opsi dropdown: id (UUID dari backend) + nama yang ditampilkan.
class FormOption {
  const FormOption({
    required this.id,
    required this.name,
    this.isWishlist = false,
  });

  final String id;
  final String name;
  final bool isWishlist;
}

class TransactionInput {
  const TransactionInput({
    required this.kind,
    required this.amount,
    required this.title,
    required this.category,
    required this.categoryId,
    required this.walletId,
    this.savingsGoalId,
    required this.source,
    required this.date,
    this.note,
  });

  final TransactionKind kind;
  final int amount;
  final String title;

  /// Nama untuk ditampilkan / mock.
  /// Pengeluaran: nama kategori. Pemasukan: nama wallet (Budget Bulanan / Tabungan).
  final String category;

  // ID untuk dikirim ke backend
  final String categoryId;
  final String walletId;
  final String? savingsGoalId; // hanya pemasukan ke Tabungan

  /// Nama wallet (Tabungan / Budget Bulanan).
  final String source;

  final DateTime date;
  final String? note;
}