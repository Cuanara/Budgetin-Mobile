class HistoryTransaction {
  const HistoryTransaction({
    required this.id,
    required this.title,
    required this.amount,
    required this.isIncome,
    required this.category,
    required this.date,
    required this.createdAt,
    this.note,
  });

  final String id;
  final String title;
  final int amount;
  final bool isIncome;
  final String category;

  /// Tanggal transaksi.
  final DateTime date;

  /// Waktu transaksi dicatat.
  final DateTime createdAt;
  final String? note;

  String get typeLabel => isIncome ? 'Pemasukan' : 'Pengeluaran';
}