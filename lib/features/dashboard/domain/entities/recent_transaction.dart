enum TransactionType { income, expense }

class RecentTransaction {
  const RecentTransaction({
    required this.id,
    required this.title,
    this.category,
    required this.amount,
    required this.type,
    this.date,
  });

  final String id;
  final String title;
  final String? category; // API belum mengirim nama kategori
  final int amount;
  final TransactionType type;
  final DateTime? date;
}